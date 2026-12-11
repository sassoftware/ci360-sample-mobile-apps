import React, {useEffect, useState} from 'react';
import {Platform, View, Text, StyleSheet} from 'react-native';
import {NavigationContainer} from '@react-navigation/native';
import {createBottomTabNavigator} from '@react-navigation/bottom-tabs';
import {createNativeStackNavigator} from '@react-navigation/native-stack';
import {SafeAreaProvider} from 'react-native-safe-area-context';

import {Colors} from './src/theme';
import {IconGlyph} from './src/icons';
import {ToastOverlay} from './src/style';
import {ALL_MODULES, enabledModules} from './src/moduleConfig';
import HomeScreen from './src/screens/HomeScreen';
import InfoScreen from './src/screens/InfoScreen';
import SettingsScreen from './src/screens/SettingsScreen';
import ConfigScreen from './src/screens/ConfigScreen';
import DiagnosticsScreen from './src/screens/DiagnosticsScreen';
import LocationScreen from './src/screens/LocationScreen';
import ProfileScreen from './src/screens/ProfileScreen';
import NotificationsScreen from './src/screens/NotificationsScreen';
import SpotDefinitionsScreen from './src/screens/SpotDefinitionsScreen';
import DebugLogScreen from './src/screens/DebugLogScreen';
import {DetachIdentityScreen, DetachReinitializeScreen} from './src/screens/IdentityScreens';
import {
  EventsHubScreen,
  CustomEventScreen,
  NewPageEventScreen,
  ProductViewCartEventScreen,
} from './src/screens/EventsScreens';

const Tab = createBottomTabNavigator();
const HomeStack = createNativeStackNavigator();
const InfoStack = createNativeStackNavigator();
const SettingsStack = createNativeStackNavigator();

// The top bar is always "CI 360 Sample Mobile App" -- it never changes per screen. Each screen's
// own title/icon is rendered in-content via Style's ScreenHeader, matching the Kotlin/Swift/
// Flutter apps exactly (a fixed app-level bar, plus a per-screen header below it).
const FIXED_TITLE = 'CI 360 Sample Mobile App';
const screenOptions = {
  headerStyle: {backgroundColor: Colors.primary},
  headerTintColor: '#fff',
  headerTitle: FIXED_TITLE,
};

function HomeStackScreen({enabled}: {enabled: Set<string>}) {
  return (
    <HomeStack.Navigator screenOptions={screenOptions}>
      <HomeStack.Screen name="Home">{() => <HomeScreen enabled={enabled} />}</HomeStack.Screen>
      <HomeStack.Screen name="DetachIdentity" component={DetachIdentityScreen} />
      <HomeStack.Screen name="DetachReinitialize" component={DetachReinitializeScreen} />
      <HomeStack.Screen name="EventsHub" component={EventsHubScreen} />
      <HomeStack.Screen name="CustomEvent" component={CustomEventScreen} />
      <HomeStack.Screen name="NewPageEvent" component={NewPageEventScreen} />
      <HomeStack.Screen name="ProductViewCartEvent" component={ProductViewCartEventScreen} />
      <HomeStack.Screen name="Profile" component={ProfileScreen} />
      <HomeStack.Screen name="Diagnostics" component={DiagnosticsScreen} />
      <HomeStack.Screen name="Location" component={LocationScreen} />
      <HomeStack.Screen name="Notifications" component={NotificationsScreen} />
      <HomeStack.Screen name="SpotDefinitions" component={SpotDefinitionsScreen} />
    </HomeStack.Navigator>
  );
}

function InfoStackScreen() {
  return (
    <InfoStack.Navigator screenOptions={screenOptions}>
      <InfoStack.Screen name="Info" component={InfoScreen} />
    </InfoStack.Navigator>
  );
}

function SettingsStackScreen({enabled}: {enabled: Set<string>}) {
  return (
    <SettingsStack.Navigator screenOptions={screenOptions}>
      <SettingsStack.Screen name="Settings">{() => <SettingsScreen enabled={enabled} />}</SettingsStack.Screen>
      <SettingsStack.Screen name="Config" component={ConfigScreen} />
      <SettingsStack.Screen name="DebugLog" component={DebugLogScreen} />
    </SettingsStack.Navigator>
  );
}

export default function App(): React.JSX.Element {
  const [enabled, setEnabled] = useState<Set<string>>(new Set(ALL_MODULES));

  useEffect(() => {
    let cancelled = false;
    const poll = async () => {
      const next = await enabledModules();
      if (!cancelled) setEnabled(next);
    };
    poll();
    const id = setInterval(poll, 1000);
    return () => {
      cancelled = true;
      clearInterval(id);
    };
  }, []);

  if (enabled.size === 0) {
    return (
      <View style={styles.empty}>
        <Text style={styles.emptyText}>No modules enabled</Text>
      </View>
    );
  }

  return (
    <SafeAreaProvider>
      <View style={styles.root}>
        <NavigationContainer>
          <Tab.Navigator screenOptions={{headerShown: false, tabBarActiveTintColor: Colors.primary}}>
            {enabled.has('home') && (
              <Tab.Screen
                name="HomeTab"
                options={{title: 'Home', tabBarIcon: ({color, size}) => <IconGlyph id="home" size={size} color={color} />}}>
                {() => <HomeStackScreen enabled={enabled} />}
              </Tab.Screen>
            )}
            {enabled.has('info') && (
              <Tab.Screen
                name="InfoTab"
                component={InfoStackScreen}
                options={{title: 'Info', tabBarIcon: ({color, size}) => <IconGlyph id="info" size={size} color={color} />}}
              />
            )}
            {enabled.has('settings') && (
              <Tab.Screen
                name="SettingsTab"
                options={{title: 'Settings', tabBarIcon: ({color, size}) => <IconGlyph id="settings" size={size} color={color} />}}>
                {() => <SettingsStackScreen enabled={enabled} />}
              </Tab.Screen>
            )}
          </Tab.Navigator>
        </NavigationContainer>
        {Platform.OS === 'ios' && <ToastOverlay />}
      </View>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  empty: {flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: Colors.background},
  emptyText: {color: Colors.muted},
  root: {flex: 1},
});
