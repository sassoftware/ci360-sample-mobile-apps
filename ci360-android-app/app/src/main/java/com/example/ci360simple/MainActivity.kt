package com.example.ci360simple

import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.widget.Toolbar
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import com.google.android.material.bottomnavigation.BottomNavigationView
import com.sas.mkt.mobile.sdk.util.SLog

// Step 3: Home / Info / Settings navigation shell, no module content yet. Single Activity --
// bottom nav swaps top-level screens, an internal back-stack (not multiple Activities) handles
// drilling into a sub-screen, so there's always exactly one obvious way to move around.
class MainActivity : AppCompatActivity() {

    private lateinit var toolbar: Toolbar
    private lateinit var content: FrameLayout
    private lateinit var bottomNav: BottomNavigationView
    private lateinit var tenantStore: TenantConfigStore
    private var currentTab = R.id.nav_home
    private val debugLog = DebugLogStore()
    private val selectedDebugLevels = DebugLevel.entries.toMutableSet()
    private val spotSettingsStore by lazy { SpotSettingsStore(this) }
    private val messageInbox = MessageInboxStore()
    private val serverSideClient = ServerSideClient()
    private var interstitialAd: com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd? = null
    private val spotCallbacks = mutableSetOf<com.sas.mkt.mobile.sdk.SASCollector.SpotDataCallback>()
    private val locationPermissionLauncher =
        registerForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestMultiplePermissions()) { results ->
            val granted = results.values.any { it }
            log("Location", if (granted) "Location permission granted" else "Location permission denied", if (granted) DebugLevel.SUCCESS else DebugLevel.WARNING)
        }
    private val notificationPermissionLauncher =
        registerForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestPermission()) { granted ->
            log("Notifications", if (granted) "Notification permission granted" else "Notification permission denied", if (granted) DebugLevel.SUCCESS else DebugLevel.WARNING)
        }
    private var onSubScreen = false
    private val modulesFile by lazy { java.io.File(getExternalFilesDir(null), "modules.json") }
    private var lastModulesModified = 0L
    private val refreshHandler = android.os.Handler(android.os.Looper.getMainLooper())

    /** Live-watches modules.json (an external tool writes it) so Home
     * and Settings redraw within ~1s of a module being added/removed -- no manual tab-switch
     * needed to see the change, which is the whole point for a "watch it happen" demo. With zero
     * modules enabled, even the bottom nav bar itself is hidden -- a truly empty app shell. */
    private val moduleWatcher = object : Runnable {
        override fun run() {
            val modified = modulesFile.lastModified()
            if (modified != lastModulesModified) {
                lastModulesModified = modified
                if (!onSubScreen) {
                    refreshShell()
                }
            }
            refreshHandler.postDelayed(this, 1000)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The SDK is silent by default -- the reference app's MainActivity sets this once at
        // startup (kotlin/app/.../MainActivity.kt:153), which is why it always logged verbosely
        // and this app didn't until now.
        SLog.setLevel(SLog.DEBUG)
        tenantStore = TenantConfigStore(this)
        if ("notifications" in ModuleConfig.enabled(this)) {
            configureMobileMessaging()
        }
        lastModulesModified = modulesFile.lastModified()
        refreshHandler.postDelayed(moduleWatcher, 1000)

        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }

        toolbar = Toolbar(this).apply {
            setBackgroundColor(ContextCompat.getColor(context, R.color.ci360_primary))
            setTitleTextColor(Color.WHITE)
            title = "CI 360 Sample Mobile App"
        }
        setSupportActionBar(toolbar)

        content = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
            setBackgroundColor(ContextCompat.getColor(context, R.color.ci360_background))
        }

        bottomNav = BottomNavigationView(this).apply {
            inflateMenu(R.menu.bottom_nav)
            itemIconTintList = ContextCompat.getColorStateList(context, R.color.nav_item_tint)
            itemTextColor = ContextCompat.getColorStateList(context, R.color.nav_item_tint)
            setOnItemSelectedListener { item ->
                currentTab = item.itemId
                showTab(item.itemId)
                true
            }
        }

        root.addView(toolbar)
        root.addView(content)
        root.addView(bottomNav)
        setContentView(root)

        // API 35 enforces edge-to-edge by default; without this the toolbar draws under the status bar.
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            view.setPadding(view.paddingLeft, bars.top, view.paddingRight, 0)
            insets
        }

        refreshShell()
    }

    override fun onSupportNavigateUp(): Boolean {
        showTab(currentTab)
        return true
    }

    /** "home"/"info"/"settings" are entries in the same modules.json enabled set as the SDK
     * modules -- each bottom-nav tab appears independently as it's added, same as any module
     * row, instead of all three showing up as one fixed block. With none enabled, the nav bar
     * itself is hidden and a placeholder shows -- there's nowhere meaningful to navigate to yet. */
    private fun refreshShell() {
        val enabled = ModuleConfig.enabled(this)
        val tabOrder = listOf(R.id.nav_home to "home", R.id.nav_info to "info", R.id.nav_settings to "settings")
        val visibleTabs = tabOrder.filter { (_, key) -> key in enabled }
        if (visibleTabs.isEmpty()) {
            bottomNav.visibility = View.GONE
            onSubScreen = false
            supportActionBar?.setDisplayHomeAsUpEnabled(false)
            toolbar.navigationIcon = null
            showScreen(emptyShellScreen())
            return
        }
        bottomNav.visibility = View.VISIBLE
        tabOrder.forEach { (menuId, key) -> bottomNav.menu.findItem(menuId)?.isVisible = key in enabled }
        if (visibleTabs.none { it.first == currentTab }) {
            currentTab = visibleTabs.first().first
            bottomNav.selectedItemId = currentTab
        }
        showTab(currentTab)
    }

    private fun emptyShellScreen(): View = FrameLayout(this).apply {
        layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)
        addView(
            LinearLayout(this@MainActivity).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER
                setPadding(Style.dp(this@MainActivity, 32), 0, Style.dp(this@MainActivity, 32), 0)
                addView(
                    TextView(this@MainActivity).apply {
                        text = "No modules enabled"
                        textSize = 18f
                        gravity = Gravity.CENTER
                        setTypeface(typeface, Typeface.BOLD)
                        setTextColor(ContextCompat.getColor(context, R.color.ci360_text))
                    },
                )
                addView(
                    TextView(this@MainActivity).apply {
                        text = "Waiting for modules.json to enable at least one module."
                        textSize = 14f
                        gravity = Gravity.CENTER
                        setPadding(0, Style.dp(this@MainActivity, 8), 0, 0)
                        setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
                    },
                )
            },
            FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.CENTER),
        )
    }

    private fun showTab(id: Int) {
        onSubScreen = false
        supportActionBar?.setDisplayHomeAsUpEnabled(false)
        toolbar.navigationIcon = null
        when (id) {
            R.id.nav_home -> showScreen(homeScreen())
            R.id.nav_info -> showScreen(infoScreen())
            R.id.nav_settings -> showScreen(settingsScreen())
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        refreshHandler.removeCallbacks(moduleWatcher)
    }

    /** Drill into a sub-screen (e.g. App Configuration) with a back arrow that returns to the tab. */
    private fun pushScreen(view: View) {
        onSubScreen = true
        supportActionBar?.setDisplayHomeAsUpEnabled(true)
        toolbar.setNavigationOnClickListener { showTab(currentTab) }
        content.removeAllViews()
        content.addView(view)
    }

    private fun showScreen(view: View) {
        content.removeAllViews()
        content.addView(view)
    }

    private fun scrollableColumn(): Pair<ScrollView, LinearLayout> {
        val column = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val scroll = ScrollView(this).apply { addView(column) }
        return scroll to column
    }

    private fun homeScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "home", "Home Screen"))
        column.addView(Style.divider(this))

        // Dynamic add/remove: which rows appear is read from an externally-pushed modules.json
        // rather than being fixed in code.
        val enabled = ModuleConfig.enabled(this)
        val sdkControlRows = buildList {
            if ("initialize" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Initialize CI 360",
                        "Initialize CI 360 mobile SDK",
                        iconId = "initialize",
                        onClick = {
                            val config = tenantStore.current()
                            if (config == null) {
                                toast("Save a tenant config first")
                                log("CI 360", "Save a tenant config first", DebugLevel.WARNING)
                            } else {
                                try {
                                    applyTenantConfig(config)
                                    toast("Initialize called")
                                    log("CI 360", "Initialize called", DebugLevel.SUCCESS)
                                } catch (error: Throwable) {
                                    toast("Initialize failed: ${error}")
                                    log("CI 360", "Initialize failed: $error", DebugLevel.ERROR)
                                }
                            }
                        },
                    ),
                )
            }
            if ("resetDeviceId" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Reset Device ID",
                        "Reset the CI 360 device ID",
                        iconId = "resetDeviceId",
                        onClick = {
                            com.sas.mkt.mobile.sdk.SASCollector.getInstance().resetDeviceID()
                            toast("Device ID reset")
                            log("CI 360", "Device ID reset", DebugLevel.SUCCESS)
                        },
                    ),
                )
            }
            if ("detachIdentity" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Detach Identity",
                        "Detach the current CI 360 identity",
                        iconId = "detachIdentity",
                        navigable = true,
                        onClick = { pushScreen(detachIdentityScreen(reinitialize = false)) },
                    ),
                )
            }
            if ("detachReinitialize" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Detach & Re-Initialize",
                        "Detach identity and initialize CI 360",
                        iconId = "detachReinitialize",
                        navigable = true,
                        onClick = { pushScreen(detachIdentityScreen(reinitialize = true)) },
                    ),
                )
            }
            if ("newSession" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "New Session",
                        "Restart SDK collection without changing identity",
                        iconId = "newSession",
                        onClick = {
                            val config = tenantStore.current()
                            if (config == null) {
                                toast("Save a tenant config first")
                                log("CI 360", "Save a tenant config first", DebugLevel.WARNING)
                            } else {
                                // Reapply the saved config, not just shutdown()+initialize() alone --
                                // a bare restart falls back to whatever's in assets/SASCollector.properties.
                                applyTenantConfig(config)
                                toast("New session started")
                                log("CI 360", "New session started", DebugLevel.SUCCESS)
                            }
                        },
                    ),
                )
            }
            if ("spotDefinitions" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Spot Definitions",
                        "Edit content and search Spot IDs",
                        iconId = "spotDefinitions",
                        navigable = true,
                        onClick = { pushScreen(spotDefinitionsScreen()) },
                    ),
                )
            }
        }

        // "Features" mirrors the reference app's own "features" manifest group (vs. "sdkControls"
        // above) -- visitor-facing capabilities rather than direct SDK lifecycle calls.
        val featureRows = buildList {
            if ("profile" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Profile",
                        "Associate a known identity with this visitor",
                        iconId = "profile",
                        navigable = true,
                        onClick = { pushScreen(profileScreen()) },
                    ),
                )
            }
            if ("events" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Events",
                        "Send mobile app events",
                        iconId = "events",
                        navigable = true,
                        onClick = { pushScreen(eventsScreen()) },
                    ),
                )
            }
            if ("notifications" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Notifications",
                        "In-app and push message inbox",
                        iconId = "notifications",
                        navigable = true,
                        onClick = { pushScreen(notificationsScreen()) },
                    ),
                )
            }
            if ("content" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Content",
                        "Interstitial, inline, and data-only spots",
                        iconId = "content",
                        navigable = true,
                        onClick = { pushScreen(contentScreen()) },
                    ),
                )
            }
            if ("search" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Search",
                        "JSON and HTML search spots",
                        iconId = "search",
                        navigable = true,
                        onClick = { pushScreen(searchScreen()) },
                    ),
                )
            }
            if ("diagnostics" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Diagnostics",
                        "SDK values, runtime config, permissions",
                        iconId = "diagnostics",
                        navigable = true,
                        onClick = { pushScreen(diagnosticsScreen()) },
                    ),
                )
            }
            if ("location" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Location & Geofence",
                        "Start or stop CI 360 location monitoring",
                        iconId = "location",
                        navigable = true,
                        onClick = { pushScreen(locationScreen()) },
                    ),
                )
            }
            if ("serverEvents" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Server-Side APIs",
                        "Send visitor events via the server-side gateway",
                        iconId = "serverEvents",
                        navigable = true,
                        onClick = { pushScreen(serverEventsScreen()) },
                    ),
                )
            }
            if ("serverContent" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Server-Side Content",
                        "Fetch content via the server-side gateway",
                        iconId = "serverContent",
                        navigable = true,
                        onClick = { pushScreen(serverContentScreen()) },
                    ),
                )
            }
        }

        if (sdkControlRows.isEmpty() && featureRows.isEmpty()) {
            column.addView(Style.sectionLabel(this, "SDK Control"))
            column.addView(
                Style.cardGroup(this, Style.cardRow(this, "No modules enabled", "Push a modules.json to enable one")),
            )
        } else {
            if (sdkControlRows.isNotEmpty()) {
                column.addView(Style.sectionLabel(this, "SDK Control"))
                column.addView(Style.cardGroup(this, *sdkControlRows.toTypedArray()))
            }
            if (featureRows.isNotEmpty()) {
                column.addView(Style.sectionLabel(this, "Features"))
                column.addView(Style.cardGroup(this, *featureRows.toTypedArray()))
            }
        }
        return scroll
    }

    /** Events hub -- Custom Event, newPage Event, and Product View: Cart Event are three
     * equally-modular sub-screens grouped under one Home row, each one action + its own fields. */
    private fun eventsScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "events", "Events"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Events"))
        column.addView(
            Style.cardGroup(
                this,
                Style.cardRow(
                    this,
                    "Custom Event",
                    "Send a named app event with attributes",
                    iconId = "events",
                    navigable = true,
                    onClick = { pushScreen(customEventScreen()) },
                ),
                Style.cardRow(
                    this,
                    "newPage Event",
                    "Track a page view by URI",
                    iconId = "events",
                    navigable = true,
                    onClick = { pushScreen(newPageEventScreen()) },
                ),
                Style.cardRow(
                    this,
                    "Product View: Cart Event",
                    "Send a product view or cart event",
                    iconId = "events",
                    navigable = true,
                    onClick = { pushScreen(productViewCartEventScreen()) },
                ),
            ),
        )
        return scroll
    }

    private fun customEventScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "events", "Custom Event"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Custom Event"))
        val (eventNameRow, eventNameField) = Style.fieldRow(this, "Event Name", "test")
        val (attributesRow, attributesField) = Style.fieldRow(this, "Attributes (JSON)", "{}")
        column.addView(Style.cardGroup(this, eventNameRow, attributesRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Send Event") {
                    val name = eventNameField.text.toString().trim()
                    if (name.isEmpty()) {
                        toast("Event name required")
                        log("Events", "Event name required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    val attributes = try {
                        jsonToStringMap(attributesField.text.toString().ifBlank { "{}" })
                    } catch (error: Exception) {
                        toast("Invalid attributes JSON: ${error.message}")
                        log("Events", "Invalid attributes JSON: ${error.message}", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    try {
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
                        toast("Sent event: $name")
                        log("Events", "Sent event: $name", DebugLevel.SUCCESS)
                    } catch (error: Throwable) {
                        toast("Send event failed: $error")
                        log("Events", "Send event failed: $error", DebugLevel.ERROR)
                    }
                },
            ),
        )
        return scroll
    }

    private fun newPageEventScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "events", "newPage Event"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "newPage Event"))
        val (uriRow, uriField) = Style.fieldRow(this, "URI", "/")
        column.addView(Style.cardGroup(this, uriRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Track Page") {
                    val uri = uriField.text.toString().trim().ifBlank { "/" }
                    try {
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().newPage(uri)
                        toast("Tracked page: $uri")
                        log("Events", "Tracked page: $uri", DebugLevel.SUCCESS)
                    } catch (error: Throwable) {
                        toast("Track page failed: $error")
                        log("Events", "Track page failed: $error", DebugLevel.ERROR)
                    }
                },
            ),
        )
        return scroll
    }

    /** Timestamp/Type/Function/Actual Code table of recent SDK/app activity, filterable by level. */
    private fun debugLogScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "debug", "Debug Log"))
        column.addView(Style.divider(this))

        val actionsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(Style.dp(this@MainActivity, 24), 0, Style.dp(this@MainActivity, 24), Style.dp(this@MainActivity, 8))
        }
        actionsRow.addView(
            Style.filterChip(this, "ALL", selectedDebugLevels.size == DebugLevel.entries.size) {
                if (selectedDebugLevels.size == DebugLevel.entries.size) {
                    selectedDebugLevels.clear()
                } else {
                    selectedDebugLevels.clear()
                    selectedDebugLevels.addAll(DebugLevel.entries)
                }
                refreshDebugLogScreen()
            },
            LinearLayout.LayoutParams(Style.dp(this, 56), LinearLayout.LayoutParams.WRAP_CONTENT),
        )
        actionsRow.addView(View(this), LinearLayout.LayoutParams(0, 0, 1f))
        actionsRow.addView(
            Style.filterChip(this, "Clear", active = false, danger = true) {
                debugLog.clear()
                refreshDebugLogScreen()
            },
            LinearLayout.LayoutParams(Style.dp(this, 62), LinearLayout.LayoutParams.WRAP_CONTENT),
        )
        column.addView(actionsRow)

        val filtersRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(Style.dp(this@MainActivity, 24), 0, Style.dp(this@MainActivity, 24), Style.dp(this@MainActivity, 12))
        }
        DebugLevel.entries.forEachIndexed { index, level ->
            filtersRow.addView(
                Style.filterChip(this, level.name, level in selectedDebugLevels) {
                    if (level in selectedDebugLevels) selectedDebugLevels -= level else selectedDebugLevels += level
                    refreshDebugLogScreen()
                },
                LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                    if (index > 0) marginStart = Style.dp(this@MainActivity, 4)
                },
            )
        }
        column.addView(filtersRow)

        val tablePadding = Style.dp(this, 24)
        column.addView(
            Style.debugTableRow(this, "Timestamp", "Type", "Function", "Actual Code", header = true).apply {
                setPadding(tablePadding, paddingTop, tablePadding, paddingBottom)
            },
        )

        val entries = debugLog.snapshot(selectedDebugLevels)
        if (entries.isEmpty()) {
            val message = if (debugLog.snapshot().isNotEmpty() && selectedDebugLevels.isEmpty()) {
                "No filters selected. Tap ALL to show log entries."
            } else {
                "No log entries yet."
            }
            column.addView(TextView(this).apply {
                text = message
                textSize = 13f
                setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
                gravity = Gravity.CENTER
                setPadding(Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 24), Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 24))
            })
        } else {
            entries.forEach { entry ->
                val typeColor = when (entry.level) {
                    DebugLevel.SUCCESS -> ContextCompat.getColor(this, R.color.ci360_green)
                    DebugLevel.WARNING -> ContextCompat.getColor(this, R.color.ci360_amber)
                    DebugLevel.ERROR -> ContextCompat.getColor(this, R.color.ci360_danger)
                    DebugLevel.INFO, DebugLevel.DEBUG -> ContextCompat.getColor(this, R.color.ci360_primary)
                }
                column.addView(
                    Style.debugTableRow(
                        this,
                        entry.time,
                        entry.level.name.lowercase(),
                        entry.source,
                        entry.message,
                        typeColor = typeColor,
                        onClick = {
                            android.app.AlertDialog.Builder(this)
                                .setTitle("${entry.source} | ${entry.level.name.lowercase()}")
                                .setMessage(entry.message)
                                .setPositiveButton("Close", null)
                                .show()
                        },
                    ).apply {
                        setPadding(tablePadding, paddingTop, tablePadding, paddingBottom)
                    },
                )
            }
        }
        return scroll
    }

    /** Rebuilds the Debug Log screen in place (filter/clear taps), without re-pushing the back stack. */
    private fun refreshDebugLogScreen() {
        content.removeAllViews()
        content.addView(debugLogScreen())
    }

    /** Detach Identity and Detach & Re-Initialize share one screen -- the reference app's
     * renderDetachIdentity(parent, reinitialize) does the same, just swapping the SDK call. */
    private fun detachIdentityScreen(reinitialize: Boolean): View {
        val title = if (reinitialize) "Detach & Re-Initialize" else "Detach Identity"
        val iconId = if (reinitialize) "detachReinitialize" else "detachIdentity"
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, iconId, title))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "$title clears the current CI 360 identity on this device."))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, title) {
                    val callback = com.sas.mkt.mobile.sdk.SASCollector.DetachIdentityCallback { success ->
                        runOnUiThread {
                            val message = "$title ${if (success) "succeeded" else "failed"}"
                            toast(message)
                            log("CI 360", message, if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
                        }
                    }
                    val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
                    if (reinitialize) collector.shutdownAndDetachIdentity(callback) else collector.detachIdentity(callback)
                },
            ),
        )
        return scroll
    }

    private fun profileScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "profile", "Profile"))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "Associate a known identity with the current CI 360 visitor."))

        column.addView(Style.sectionLabel(this, "Identity"))
        val (typeRow, typeField) = Style.fieldRow(this, "Identity type", com.sas.mkt.mobile.sdk.SASCollector.IDENTITY_TYPE_CUSTOMER_ID)
        val (valueRow, valueField) = Style.fieldRow(this, "Identity value", "")
        column.addView(Style.cardGroup(this, typeRow, valueRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Identify visitor") {
                    val type = typeField.text.toString().trim()
                    val value = valueField.text.toString().trim()
                    if (type.isBlank() || value.isBlank()) {
                        toast("Identity type and value are required")
                        log("Profile", "Identity type and value are required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().identity(type, value) { success, message ->
                        runOnUiThread {
                            val logMessage = "Identity ${if (success) "succeeded" else "failed"}: $type${message?.let { " ($it)" } ?: ""}"
                            toast(logMessage)
                            log("Profile", logMessage, if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
                        }
                    }
                },
            ),
        )

        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Identifiers"))
        val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
        column.addView(
            Style.cardGroup(
                this,
                Style.valueRow(this, "Device ID", sdkValue { collector.getDeviceID() }, selectable = true),
                Style.valueRow(this, "CI 360 ID", sdkValue { collector.getCi360Id() }, selectable = true),
            ),
        )
        return scroll
    }

    private fun diagnosticsScreen(): View {
        val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
        val activeTenant = tenantStore.current()
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "diagnostics", "Diagnostics"))
        column.addView(Style.divider(this))

        column.addView(Style.sectionLabel(this, "SDK Values"))
        if (!isSdkInitialized()) {
            column.addView(
                Style.cardGroup(this, Style.cardRow(this, "Not initialized yet", "Tap Initialize CI 360 on Home first, then Refresh")),
            )
        } else {
            column.addView(
                Style.cardGroup(
                    this,
                    Style.valueRow(this, "App Version", sdkValue { collector.getApplicationVersion() }, selectable = true),
                    Style.valueRow(this, "Tenant ID", sdkValue { collector.getTenantID() }, selectable = true),
                    Style.valueRow(this, "Tag Server", sdkValue { collector.getTagServer() }, selectable = true),
                    Style.valueRow(this, "Device ID", sdkValue { collector.getDeviceID() }, selectable = true),
                    Style.valueRow(this, "CI 360 ID", sdkValue { collector.getCi360Id() }, selectable = true),
                    Style.valueRow(this, "Session ID", sdkValue { collector.getSessionID() }, selectable = true),
                    Style.valueRow(this, "Load ID", sdkValue { collector.getLoadID() }, selectable = true),
                ),
            )
        }

        column.addView(Style.sectionLabel(this, "Runtime Override"))
        column.addView(
            Style.cardGroup(
                this,
                Style.valueRow(this, "Gateway Host", activeTenant?.tagServer?.let(::mobileTagServer)?.ifBlank { "-" } ?: "-", selectable = true),
                Style.valueRow(this, "External Tenant ID", activeTenant?.tenantId?.ifBlank { "-" } ?: "-", selectable = true),
                Style.valueRow(this, "App ID", activeTenant?.appId?.ifBlank { "-" } ?: "-", selectable = true),
            ),
        )

        column.addView(Style.sectionLabel(this, "Permissions"))
        fun status(permission: String) =
            if (androidx.core.content.ContextCompat.checkSelfPermission(this, permission) == android.content.pm.PackageManager.PERMISSION_GRANTED) "granted" else "denied"
        column.addView(
            Style.cardGroup(
                this,
                Style.valueRow(this, "Fine Location", status(android.Manifest.permission.ACCESS_FINE_LOCATION)),
                Style.valueRow(this, "Coarse Location", status(android.Manifest.permission.ACCESS_COARSE_LOCATION)),
                Style.valueRow(
                    this,
                    "Background",
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) status(android.Manifest.permission.ACCESS_BACKGROUND_LOCATION) else "unavailable",
                ),
            ),
        )
        column.addView(
            Style.buttonRow(this, Style.primaryButton(this, "Refresh") { refreshDiagnosticsScreen() }),
        )
        return scroll
    }

    private fun refreshDiagnosticsScreen() {
        content.removeAllViews()
        content.addView(diagnosticsScreen())
    }

    private fun spotDefinitionsScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "spotDefinitions", "Spot Definitions"))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "Spot IDs used by Content, Search, and Server-Side Content."))

        val current = spotSettingsStore.load()
        column.addView(Style.sectionLabel(this, "Content"))
        val (inlineRow, inlineField) = Style.fieldRow(this, "Inline Spot", current.contentInline)
        val (interstitialRow, interstitialField) = Style.fieldRow(this, "Interstitial Spot", current.contentInterstitial)
        val (dataOnlyRow, dataOnlyField) = Style.fieldRow(this, "Data Only Spot", current.contentDataOnly)
        column.addView(Style.cardGroup(this, inlineRow, interstitialRow, dataOnlyRow))

        column.addView(Style.sectionLabel(this, "Search"))
        val (jsonRow, jsonField) = Style.fieldRow(this, "JSON Spot", current.searchJson)
        val (htmlRow, htmlField) = Style.fieldRow(this, "HTML Spot", current.searchHtml)
        column.addView(Style.cardGroup(this, jsonRow, htmlRow))

        column.addView(Style.sectionLabel(this, "Server-Side APIs"))
        val (serverRow, serverField) = Style.fieldRow(this, "Spot Content", current.serverSideContent)
        column.addView(Style.cardGroup(this, serverRow))

        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Save") {
                    val fields = listOf(inlineField, interstitialField, dataOnlyField, jsonField, htmlField, serverField)
                    if (fields.any { it.text.toString().isBlank() }) {
                        toast("All spot IDs are required")
                        log("Spot Definitions", "All spot IDs are required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    spotSettingsStore.save(
                        SpotSettings(
                            contentInline = inlineField.text.toString(),
                            contentInterstitial = interstitialField.text.toString(),
                            contentDataOnly = dataOnlyField.text.toString(),
                            searchJson = jsonField.text.toString(),
                            searchHtml = htmlField.text.toString(),
                            serverSideContent = serverField.text.toString(),
                        ),
                    )
                    toast("Spot definitions saved")
                    log("Spot Definitions", "Spot definitions saved", DebugLevel.SUCCESS)
                },
                Style.dangerButton(this, "Reset Defaults") {
                    spotSettingsStore.reset()
                    toast("Spot definitions reset")
                    log("Spot Definitions", "Spot definitions reset", DebugLevel.WARNING)
                    content.removeAllViews()
                    content.addView(spotDefinitionsScreen())
                },
            ),
        )
        return scroll
    }

    /** Product View: Cart Event -- a plain addAppEvent() alongside a SASCollectorEvent +
     * addCartItem() cart send, matching the reference app's two-section descriptor screen. */
    private fun productViewCartEventScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "events", "Product View: Cart Event"))
        column.addView(Style.divider(this))

        column.addView(Style.sectionLabel(this, "Product View"))
        val (nameRow, nameField) = Style.fieldRow(this, "Event Name", "product_view")
        val (attrRow, attrField) = Style.fieldRow(this, "Product Attributes (JSON)", "{}")
        column.addView(Style.cardGroup(this, nameRow, attrRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Send Product View Event") {
                    val name = nameField.text.toString().trim()
                    if (name.isEmpty()) {
                        toast("Event name required")
                        log("Product View", "Event name required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    val attributes = try {
                        jsonToStringMap(attrField.text.toString().ifBlank { "{}" })
                    } catch (error: Exception) {
                        toast("Invalid attributes JSON: ${error.message}")
                        log("Product View", "Invalid attributes JSON: ${error.message}", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    try {
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
                        toast("Sent product view event: $name")
                        log("Product View", "Sent product view event: $name", DebugLevel.SUCCESS)
                    } catch (error: Throwable) {
                        toast("Send failed: $error")
                        log("Product View", "Send failed: $error", DebugLevel.ERROR)
                    }
                },
            ),
        )

        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Cart Item"))
        val (cartNameRow, cartNameField) = Style.fieldRow(this, "Event Name", "product_view")
        val (cartItemRow, cartItemField) = Style.fieldRow(
            this,
            "Cart Item (JSON)",
            "{\"productId\":\"probe-001\",\"productName\":\"Probe\",\"unitPrice\":\"10.00\",\"quantity\":\"1\"}",
        )
        column.addView(Style.cardGroup(this, cartNameRow, cartItemRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Send Cart Event") {
                    val name = cartNameField.text.toString().trim()
                    if (name.isEmpty()) {
                        toast("Event name required")
                        log("Cart Event", "Event name required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    val cartItem = try {
                        jsonToStringMap(cartItemField.text.toString().ifBlank { "{}" })
                    } catch (error: Exception) {
                        toast("Invalid cart item JSON: ${error.message}")
                        log("Cart Event", "Invalid cart item JSON: ${error.message}", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    if (cartItem.isEmpty()) {
                        toast("Cart item must contain at least one field")
                        log("Cart Event", "Cart item must contain at least one field", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    try {
                        val event = com.sas.mkt.mobile.sdk.SASCollectorEvent(name, LinkedHashMap())
                        event.addCartItem(cartItem)
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(event)
                        toast("Sent cart event: $name")
                        log("Cart Event", "Sent cart event: $name", DebugLevel.SUCCESS)
                    } catch (error: Throwable) {
                        toast("Send failed: $error")
                        log("Cart Event", "Send failed: $error", DebugLevel.ERROR)
                    }
                },
            ),
        )
        return scroll
    }

    private fun locationScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "location", "Location & Geofence"))
        column.addView(Style.divider(this))
        column.addView(
            Style.bodyText(this, "Start or stop CI 360 location and geofence monitoring. Android runtime location permission is required."),
        )
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Start monitoring") {
                    val fineGranted = androidx.core.content.ContextCompat.checkSelfPermission(
                        this,
                        android.Manifest.permission.ACCESS_FINE_LOCATION,
                    ) == android.content.pm.PackageManager.PERMISSION_GRANTED
                    if (!fineGranted) {
                        locationPermissionLauncher.launch(
                            arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, android.Manifest.permission.ACCESS_COARSE_LOCATION),
                        )
                        toast("Location permission requested")
                        log("Location", "Location permission requested", DebugLevel.WARNING)
                        return@primaryButton
                    }
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().startMonitoringLocation()
                    toast("Requested location monitoring")
                    log("Location", "Requested location monitoring", DebugLevel.SUCCESS)
                },
                Style.dangerButton(this, "Stop monitoring") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().disableLocationMonitoring()
                    toast("Stopped location monitoring")
                    log("Location", "Stopped location monitoring", DebugLevel.SUCCESS)
                },
            ),
        )
        return scroll
    }

    private fun notificationsScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "notifications", "Notifications"))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "In-app and push message inbox. Paste an FCM token to register or unregister it with CI 360."))

        column.addView(Style.sectionLabel(this, "FCM Registration"))
        val (tokenRow, tokenField) = Style.fieldRow(this, "FCM token", "")
        column.addView(Style.cardGroup(this, tokenRow))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Register token") {
                    val token = tokenField.text.toString().trim()
                    if (token.isBlank()) {
                        toast("FCM token required")
                        log("Notifications", "FCM token required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerForMobileMessages(token) { success ->
                        runOnUiThread {
                            toast(if (success) "Token registered" else "Token registration failed")
                            log("Notifications", if (success) "Token registered" else "Token registration failed", if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
                        }
                    }
                },
                Style.dangerButton(this, "Unregister token") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().unregisterForMobileMessages { success ->
                        runOnUiThread {
                            toast(if (success) "Token unregistered" else "Token unregistration failed")
                            log("Notifications", if (success) "Token unregistered" else "Token unregistration failed", if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
                        }
                    }
                },
            ),
        )

        if (android.os.Build.VERSION.SDK_INT >= 33) {
            column.addView(
                Style.buttonRow(
                    this,
                    Style.primaryButton(this, "Request notification permission") {
                        notificationPermissionLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)
                    },
                ),
            )
        }

        column.addView(Style.divider(this))
        val entries = messageInbox.snapshot()
        column.addView(Style.sectionLabel(this, "Inbox (${entries.size})"))
        column.addView(
            Style.buttonRow(
                this,
                Style.dangerButton(this, "Clear Inbox") {
                    messageInbox.clear()
                    toast("Inbox cleared")
                    log("Notifications", "Inbox cleared", DebugLevel.WARNING)
                    content.removeAllViews()
                    content.addView(notificationsScreen())
                },
            ),
        )
        if (entries.isEmpty()) {
            column.addView(Style.cardGroup(this, Style.cardRow(this, "No messages yet")))
        } else {
            column.addView(
                Style.cardGroup(
                    this,
                    *entries.map { entry ->
                        Style.valueRow(
                            this,
                            "${entry.kind.name} · ${entry.status.name}",
                            "${entry.time}${entry.link?.let { " · $it" } ?: ""}",
                        )
                    }.toTypedArray(),
                ),
            )
        }
        return scroll
    }

    /** Registers CI 360's push/in-app message delegate. Called once from onCreate when the
     * "notifications" module is enabled -- independent of whether the SDK is initialized yet. */
    private fun configureMobileMessaging() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            val manager = getSystemService(android.app.NotificationManager::class.java)
            val channel = android.app.NotificationChannel("ci360-marketing", "CI 360 Marketing", android.app.NotificationManager.IMPORTANCE_HIGH)
            manager.createNotificationChannel(channel)
            com.sas.mkt.mobile.sdk.SASCollector.getInstance().setPushNotificationChannelId(channel.id)
        }
        if (android.os.Build.VERSION.SDK_INT >= 33 &&
            androidx.core.content.ContextCompat.checkSelfPermission(this, android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED
        ) {
            notificationPermissionLauncher.launch(android.Manifest.permission.POST_NOTIFICATIONS)
        }
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().setAllowForegroundPushNotifications(true)
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().setMobileMessagingDelegate2(object : com.sas.mkt.mobile.sdk.iam.SASMobileMessagingDelegate2 {
            override fun dismissed() {
                runOnUiThread {
                    messageInbox.add(MessageKind.IN_APP, MessageStatus.DISMISSED)
                    log("Notifications", "In-app message dismissed", DebugLevel.INFO)
                }
            }

            override fun action(link: String?, type: com.sas.mkt.mobile.sdk.iam.SASMobileMessagingDelegate2.SASMobileMessageType?) {
                runOnUiThread {
                    val kind = if (type == com.sas.mkt.mobile.sdk.iam.SASMobileMessagingDelegate2.SASMobileMessageType.PUSH_NOTIFICATION) MessageKind.PUSH else MessageKind.IN_APP
                    messageInbox.add(kind, MessageStatus.ACTION, link)
                    log("Notifications", "Message action received${link?.let { ": $it" } ?: ""}", DebugLevel.SUCCESS)
                }
            }

            override fun getNotificationIntent(link: String?): android.content.Intent =
                android.content.Intent(this@MainActivity, MainActivity::class.java).apply {
                    if (link != null) putExtra("ci360_deep_link", link)
                }
        })
    }

    private fun contentScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "content", "Content"))
        column.addView(Style.divider(this))

        val spotSettings = spotSettingsStore.load()

        column.addView(Style.sectionLabel(this, "Interstitial Spot: ${spotSettings.contentInterstitial}"))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Show Interstitial Content") {
                    val ad = com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd(this)
                    interstitialAd = ad
                    ad.setDelegate(object : com.sas.ia.android.sdk.AdDelegate() {
                        override fun onLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
                            log("Content", "Interstitial loaded", DebugLevel.SUCCESS)
                            (loaded as? com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd)?.show()
                        }

                        override fun onDefaultLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
                            log("Content", "Interstitial default loaded", DebugLevel.WARNING)
                        }

                        override fun onLoadFailed(loaded: com.sas.ia.android.sdk.AbstractAd, code: Int, message: String, detail: String) {
                            log("Content", "Interstitial failed: $code $message $detail", DebugLevel.ERROR)
                        }

                        override fun onClosed(closed: com.sas.ia.android.sdk.AbstractAd) {
                            log("Content", "Interstitial closed")
                            interstitialAd = null
                        }
                    })
                    ad.load(spotSettings.contentInterstitial, null)
                    log("Content", "Interstitial load requested", DebugLevel.DEBUG)
                },
            ),
        )

        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Inline Spot: ${spotSettings.contentInline}"))
        val inlineAd = com.sas.mkt.mobile.sdk.ads.SASCollectorAd(this).apply {
            setDelegate(object : com.sas.ia.android.sdk.AdDelegate() {
                override fun onLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
                    log("Content", "Inline spot loaded", DebugLevel.SUCCESS)
                }

                override fun onDefaultLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
                    log("Content", "Inline default loaded", DebugLevel.WARNING)
                }

                override fun onLoadFailed(loaded: com.sas.ia.android.sdk.AbstractAd, code: Int, message: String, detail: String) {
                    log("Content", "Inline load failed: $code $message $detail", DebugLevel.ERROR)
                }

                override fun willBeginAction(ad: com.sas.ia.android.sdk.AbstractAd, url: String): Boolean {
                    log("Content", "Inline action: $url", DebugLevel.SUCCESS)
                    return true
                }
            })
        }
        column.addView(
            inlineAd,
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, Style.dp(this, 220)).apply {
                setMargins(Style.dp(this@MainActivity, 24), 0, Style.dp(this@MainActivity, 24), Style.dp(this@MainActivity, 20))
            },
        )
        inlineAd.load(spotSettings.contentInline, null)
        log("Content", "Inline load requested", DebugLevel.DEBUG)

        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Data Only Spot: ${spotSettings.contentDataOnly}"))
        val response = TextView(this).apply {
            text = "No data loaded yet"
            textSize = 12f
            setTextIsSelectable(true)
            setPadding(Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12))
        }
        column.addView(Style.cardGroup(this, response))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Load Data") {
                    loadSpot(spotSettings.contentDataOnly, "Content") { data ->
                        response.text = data
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.contentDataOnly)
                        log("Content", "registerSpotViewable() called", DebugLevel.SUCCESS)
                    }
                },
                Style.dangerButton(this, "Register Click") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.contentDataOnly)
                    toast("Click registered")
                    log("Content", "registerSpotClicked() called", DebugLevel.SUCCESS)
                },
            ),
        )
        return scroll
    }

    private fun searchScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "search", "Search"))
        column.addView(Style.divider(this))

        val spotSettings = spotSettingsStore.load()

        column.addView(Style.sectionLabel(this, "JSON Spot: ${spotSettings.searchJson}"))
        val jsonResponse = TextView(this).apply {
            text = "No JSON loaded yet"
            textSize = 12f
            setTextIsSelectable(true)
            setPadding(Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12))
        }
        column.addView(Style.cardGroup(this, jsonResponse))
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Load JSON Content") {
                    loadSpot(spotSettings.searchJson, "Search") { content ->
                        jsonResponse.text = prettyJson(content)
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchJson)
                        log("Search", "JSON spot rendered and viewable registered", DebugLevel.SUCCESS)
                    }
                },
                Style.dangerButton(this, "Register JSON Click") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.searchJson)
                    toast("Click registered")
                    log("Search", "JSON click registered", DebugLevel.SUCCESS)
                },
            ),
        )

        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "HTML Spot: ${spotSettings.searchHtml}"))
        val web = android.webkit.WebView(this).apply {
            this.settings.javaScriptEnabled = true
            setBackgroundColor(Color.WHITE)
        }
        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Load HTML Content") {
                    loadSpot(spotSettings.searchHtml, "Search") { content ->
                        if (looksLikeHtml(content)) {
                            web.loadDataWithBaseURL(null, content, "text/html", "UTF-8", null)
                        } else {
                            web.loadDataWithBaseURL(null, "<pre>${android.text.Html.escapeHtml(content)}</pre>", "text/html", "UTF-8", null)
                        }
                        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchHtml)
                        log("Search", "HTML spot rendered and viewable registered", DebugLevel.SUCCESS)
                    }
                },
                Style.dangerButton(this, "Register HTML Click") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.searchHtml)
                    toast("Click registered")
                    log("Search", "HTML click registered", DebugLevel.SUCCESS)
                },
            ),
        )
        column.addView(
            web,
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, Style.dp(this, 300)).apply {
                setMargins(Style.dp(this@MainActivity, 24), 0, Style.dp(this@MainActivity, 24), Style.dp(this@MainActivity, 20))
            },
        )
        return scroll
    }

    private fun serverEventsScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "serverEvents", "Server-Side APIs"))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "Send a visitor load event through the CI 360 server-side gateway."))

        val tenant = tenantStore.current()
        val (hostRow, hostField) = Style.fieldRow(
            this,
            "Gateway Host",
            tenant?.tagServer?.let(::mobileTagServer)?.removeSuffix("/t/mobile") ?: "",
        )
        val (tenantIdRow, tenantIdField) = Style.fieldRow(this, "External Tenant ID", tenant?.tenantId ?: "")
        val (tokenRow, tokenField) = Style.fieldRow(this, "Bearer Token", "")
        column.addView(Style.cardGroup(this, hostRow, tenantIdRow, tokenRow))

        column.addView(Style.sectionLabel(this, "Visitor Load Event"))
        val (visitorRow, visitorField) = Style.fieldRow(this, "Visitor ID", "")
        val (uriRow, uriField) = Style.fieldRow(this, "URI", "/")
        column.addView(Style.cardGroup(this, visitorRow, uriRow))

        val responseView = TextView(this).apply {
            text = "No response yet"
            textSize = 12f
            setTextIsSelectable(true)
            setPadding(Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12))
        }

        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Send Visitor Event") {
                    val config = ServerConfig(hostField.text.toString(), tenantIdField.text.toString(), tokenField.text.toString())
                    val validationError = ServerSideContract.validate(config)
                    val visitorId = visitorField.text.toString().trim()
                    if (validationError != null) {
                        toast(validationError)
                        log("Server-Side APIs", validationError, DebugLevel.ERROR)
                        return@primaryButton
                    }
                    if (visitorId.isBlank()) {
                        toast("Visitor ID is required")
                        log("Server-Side APIs", "Visitor ID is required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    val appId = tenant?.appId.orEmpty()
                    Thread {
                        try {
                            val response = serverSideClient.sendVisitorEvent(config, visitorId, uriField.text.toString().ifBlank { "/" }, appId)
                            runOnUiThread {
                                responseView.text = "HTTP ${response.status}\n${response.body}"
                                toast("Server responded: ${response.status}")
                                log("Server-Side APIs", "Visitor event succeeded: HTTP ${response.status}", DebugLevel.SUCCESS)
                            }
                        } catch (error: Exception) {
                            runOnUiThread {
                                responseView.text = "Error: ${error.message}"
                                toast("Server request failed: ${error.message}")
                                log("Server-Side APIs", "Visitor event failed: ${error.message}", DebugLevel.ERROR)
                            }
                        }
                    }.start()
                },
            ),
        )
        column.addView(Style.sectionLabel(this, "Response"))
        column.addView(Style.cardGroup(this, responseView))
        return scroll
    }

    private fun serverContentScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "serverContent", "Server-Side Content"))
        column.addView(Style.divider(this))
        column.addView(Style.bodyText(this, "Fetch personalized content through the CI 360 server-side gateway."))

        val tenant = tenantStore.current()
        val spotSettings = spotSettingsStore.load()
        val (hostRow, hostField) = Style.fieldRow(
            this,
            "Gateway Host",
            tenant?.tagServer?.let(::mobileTagServer)?.removeSuffix("/t/mobile") ?: "",
        )
        val (tenantIdRow, tenantIdField) = Style.fieldRow(this, "External Tenant ID", tenant?.tenantId ?: "")
        val (tokenRow, tokenField) = Style.fieldRow(this, "Bearer Token", "")
        column.addView(Style.cardGroup(this, hostRow, tenantIdRow, tokenRow))

        column.addView(Style.sectionLabel(this, "Spot Content: ${spotSettings.serverSideContent}"))
        val (idTypeRow, idTypeField) = Style.fieldRow(this, "Identity Type", "_ci360_id")
        val (idValueRow, idValueField) = Style.fieldRow(this, "Identity Value", sdkValue("") { com.sas.mkt.mobile.sdk.SASCollector.getInstance().getCi360Id() })
        column.addView(Style.cardGroup(this, idTypeRow, idValueRow))

        val responseView = TextView(this).apply {
            text = "No response yet"
            textSize = 12f
            setTextIsSelectable(true)
            setPadding(Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12), Style.dp(this@MainActivity, 16), Style.dp(this@MainActivity, 12))
        }

        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Fetch Content") {
                    val config = ServerConfig(hostField.text.toString(), tenantIdField.text.toString(), tokenField.text.toString())
                    val validationError = ServerSideContract.validate(config)
                    val idValue = idValueField.text.toString().trim()
                    if (validationError != null) {
                        toast(validationError)
                        log("Server-Side Content", validationError, DebugLevel.ERROR)
                        return@primaryButton
                    }
                    if (idValue.isBlank()) {
                        toast("Identity Value is required")
                        log("Server-Side Content", "Identity Value is required", DebugLevel.ERROR)
                        return@primaryButton
                    }
                    Thread {
                        try {
                            val response = serverSideClient.fetchContent(config, idTypeField.text.toString(), idValue, spotSettings.serverSideContent)
                            runOnUiThread {
                                responseView.text = "HTTP ${response.status}\n${response.body}"
                                toast("Server responded: ${response.status}")
                                log("Server-Side Content", "Fetch succeeded: HTTP ${response.status}", DebugLevel.SUCCESS)
                            }
                        } catch (error: Exception) {
                            runOnUiThread {
                                responseView.text = "Error: ${error.message}"
                                toast("Fetch failed: ${error.message}")
                                log("Server-Side Content", "Fetch failed: ${error.message}", DebugLevel.ERROR)
                            }
                        }
                    }.start()
                },
                Style.dangerButton(this, "Register Click") {
                    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.serverSideContent)
                    toast("Click registered")
                    log("Server-Side Content", "registerSpotClicked() called", DebugLevel.SUCCESS)
                },
            ),
        )
        column.addView(Style.sectionLabel(this, "Response"))
        column.addView(Style.cardGroup(this, responseView))
        return scroll
    }

    /** Shared async spot-data loader -- Content's data-only spot, both Search variants, and
     * Server-Side Content's native path all go through this, matching the reference app's loadSpot(). */
    private fun loadSpot(spotId: String, source: String, render: (String) -> Unit) {
        if (spotId.isBlank()) {
            log(source, "Spot ID is empty", DebugLevel.ERROR)
            return
        }
        lateinit var callback: com.sas.mkt.mobile.sdk.SASCollector.SpotDataCallback
        callback = object : com.sas.mkt.mobile.sdk.SASCollector.SpotDataCallback {
            override fun data(id: String, data: String) {
                runOnUiThread {
                    spotCallbacks.remove(callback)
                    render(data)
                }
            }

            override fun noData(id: String) {
                runOnUiThread {
                    spotCallbacks.remove(callback)
                    log(source, "No content for spot", DebugLevel.WARNING)
                }
            }

            override fun failure(id: String, code: Int, message: String) {
                runOnUiThread {
                    spotCallbacks.remove(callback)
                    log(source, "Spot load failed: $code $message", DebugLevel.ERROR)
                }
            }
        }
        spotCallbacks += callback
        log(source, "loadSpotData() called", DebugLevel.DEBUG)
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().loadSpotData(spotId, callback)
    }

    private fun prettyJson(value: String): String = try {
        val trimmed = value.trim()
        when {
            trimmed.startsWith("{") -> org.json.JSONObject(trimmed).toString(2)
            trimmed.startsWith("[") -> org.json.JSONArray(trimmed).toString(2)
            else -> value
        }
    } catch (error: Exception) {
        value
    }

    private fun looksLikeHtml(value: String): Boolean {
        val normalized = value.trim().lowercase()
        return normalized.startsWith("<!doctype html") || normalized.startsWith("<html") || normalized.contains("<body")
    }

    private fun jsonToStringMap(json: String): LinkedHashMap<String, String> {
        val parsed = org.json.JSONObject(json)
        val map = LinkedHashMap<String, String>()
        parsed.keys().forEach { key -> map[key] = parsed.get(key).toString() }
        return map
    }

    /** The SDK wants the /t/mobile suffix; the stored value stays the plain base URL. */
    private fun mobileTagServer(value: String): String {
        var base = value.trim().trimEnd('/').replace(Regex("(?i)(?:/t/mobile)+$"), "")
        if (base.isNotEmpty() && !base.startsWith("http://", ignoreCase = true) && !base.startsWith("https://", ignoreCase = true)) {
            base = "https://$base"
        }
        return if (base.isEmpty()) base else "$base/t/mobile"
    }

    /** Pushes a tenant config into the live SDK so it actually takes effect immediately -- not
     * just on the next cold app start. Two SDK behaviors, both confirmed via live logcat and
     * live network traffic (not getters -- getters update regardless of whether traffic moved):
     *   1. MidtierServices (the networking layer) is built only inside initialize() and caches
     *      tag.server at that moment; setters called afterward update the getters but never
     *      redirect real traffic on their own.
     *   2. initialize() is a no-op (logs "SASCollector already initialized") if isInitialized()
     *      is already true, so a second initialize() alone does not rebuild MidtierServices.
     * This app no longer bundles assets/SASCollector.properties -- that file used to reload
     * unconditionally on every initialize() and always won over the setters regardless of call
     * order. With it removed, setter values persist untouched, so shutdown() -> setters ->
     * initialize() reliably rebuilds MidtierServices against the new config every time. Called
     * from the Config screen's Save button, the Initialize button, and New Session. */
    private fun applyTenantConfig(config: TenantConfig) {
        val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
        if (collector.isInitialized()) collector.shutdown()
        if (config.tenantId.isNotBlank()) collector.setTenantID(config.tenantId)
        if (config.appId.isNotBlank()) collector.setApplicationID(config.appId)
        if (config.tagServer.isNotBlank()) collector.setTagServer(mobileTagServer(config.tagServer))
        collector.initialize(applicationContext)
    }

    private fun toast(message: String) {
        // Android never logs Toast text to logcat -- mirror it so the log stream shows a clean
        // trail of app-level actions (this tag) alongside the SDK's own SASCollector lines.
        android.util.Log.d("CI360Simple", message)
        android.widget.Toast.makeText(this, message, android.widget.Toast.LENGTH_SHORT).show()
    }

    private fun log(source: String, message: String, level: DebugLevel = DebugLevel.INFO) {
        debugLog.add(source, message, level)
    }

    /** Several SASCollector getters (getApplicationVersion, getDeviceID, getCi360Id, ...) throw a
     * NullPointerException inside the SDK itself if initialize() was never called this session --
     * crashing the whole app. Screens that read them must check this first. */
    private fun isSdkInitialized(): Boolean =
        try {
            com.sas.mkt.mobile.sdk.SASCollector.getInstance().isInitialized()
        } catch (error: Throwable) {
            false
        }

    private fun sdkValue(fallback: String = "-", fetch: () -> String?): String =
        if (isSdkInitialized()) {
            try {
                fetch() ?: fallback
            } catch (error: Throwable) {
                fallback
            }
        } else {
            fallback
        }

    private fun infoScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "info", "Info"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Application"))

        val config = tenantStore.current()
        val deviceId = runCatching { com.sas.mkt.mobile.sdk.SASCollector.getInstance().deviceID }
            .getOrNull()?.takeIf { it.isNotBlank() } ?: "Unavailable"
        // SASCollector.jar has no runtime getSDKVersion() call, and Android's dex packaging
        // drops the jar's own META-INF/MANIFEST.MF (Package.getImplementationVersion() returns
        // a bogus "0.0", confirmed live) -- so this is read from the jar itself
        // (unzip -p SASCollector.jar META-INF/MANIFEST.MF | grep Implementation-Version) and
        // needs updating by hand whenever libs/SASCollector.jar is upgraded.
        val sdkVersion = "1.90.1"

        column.addView(
            Style.cardGroup(
                this,
                Style.valueRow(this, "Application", "CI 360 Sample Mobile App"),
                Style.valueRow(this, "SDK Version", sdkVersion),
                Style.valueRow(this, "Tenant ID", config?.tenantId?.takeIf { it.isNotBlank() } ?: "-"),
                Style.valueRow(this, "App ID", config?.appId?.takeIf { it.isNotBlank() } ?: "-"),
                Style.valueRow(this, "Tag Server", config?.tagServer?.takeIf { it.isNotBlank() } ?: "-"),
                // Step 5: Device ID added as one more row in this same list -- no separate block.
                Style.valueRow(this, "Device ID", deviceId, selectable = true),
            ),
        )
        return scroll
    }

    private fun settingsScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "settings", "Settings"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "Settings"))
        column.addView(
            Style.cardGroup(
                this,
                Style.cardRow(
                    this,
                    "App Configuration",
                    "Tenant ID, App ID, Tag Server",
                    navigable = true,
                    onClick = { pushScreen(configScreen()) },
                ),
            ),
        )

        val enabled = ModuleConfig.enabled(this)
        val sdkControlRows = buildList {
            if ("debugLog" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Debug Log",
                        "View recent SDK and app activity",
                        iconId = "debug",
                        navigable = true,
                        onClick = { pushScreen(debugLogScreen()) },
                    ),
                )
            }
            if ("disableSdk" in enabled) {
                add(
                    Style.cardRow(
                        this@MainActivity,
                        "Disable SDK",
                        "Turn CI 360 collection off",
                        iconId = "disable",
                        onClick = {
                            com.sas.mkt.mobile.sdk.SASCollector.getInstance().shutdown()
                            toast("SDK shutdown called")
                            log("CI 360", "SDK shutdown called", DebugLevel.SUCCESS)
                        },
                    ),
                )
            }
        }
        if (sdkControlRows.isNotEmpty()) {
            column.addView(Style.sectionLabel(this, "SDK Control"))
            column.addView(Style.cardGroup(this, *sdkControlRows.toTypedArray()))
        }
        return scroll
    }

    /** Step 4: single-record config -- Save or Clear only, no preset list, no refresh, no active status. */
    private fun configScreen(): View {
        val (scroll, column) = scrollableColumn()
        column.addView(Style.screenHeader(this, "config", "App Configuration"))
        column.addView(Style.divider(this))
        column.addView(Style.sectionLabel(this, "App Configuration"))

        val existing = tenantStore.current()
        val (tenantIdRow, tenantIdField) = Style.fieldRow(this, "Tenant ID", existing?.tenantId ?: "")
        val (appIdRow, appIdField) = Style.fieldRow(this, "App ID", existing?.appId ?: "")
        val (tagServerRow, tagServerField) = Style.fieldRow(this, "Tag Server", existing?.tagServer ?: "")
        column.addView(Style.cardGroup(this, tenantIdRow, appIdRow, tagServerRow))

        column.addView(
            Style.buttonRow(
                this,
                Style.primaryButton(this, "Save") {
                    val config = TenantConfig(
                        tenantIdField.text.toString().trim(),
                        appIdField.text.toString().trim(),
                        tagServerField.text.toString().trim(),
                    )
                    tenantStore.save(config)
                    try {
                        applyTenantConfig(config)
                        android.widget.Toast.makeText(this, "Saved and applied", android.widget.Toast.LENGTH_SHORT).show()
                        log("CI 360", "Tenant config saved and applied", DebugLevel.SUCCESS)
                    } catch (error: Throwable) {
                        android.widget.Toast.makeText(this, "Saved, but apply failed: $error", android.widget.Toast.LENGTH_SHORT).show()
                        log("CI 360", "Tenant config saved but apply failed: $error", DebugLevel.ERROR)
                    }
                },
                Style.dangerButton(this, "Clear") {
                    tenantStore.clear()
                    tenantIdField.setText("")
                    appIdField.setText("")
                    tagServerField.setText("")
                    android.widget.Toast.makeText(this, "Tenant cleared", android.widget.Toast.LENGTH_SHORT).show()
                },
            ),
        )
        return scroll
    }
}
