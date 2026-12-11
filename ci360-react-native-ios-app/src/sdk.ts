import * as Ci360 from 'mobile-sdk-react-native';
import {logEvent} from './debugLog';

const APP_VERSION = '1.0.0';

// Thin promise-friendly wrapper around the native bridge's callback-style getters,
// plus a client-side isInitialized flag (the native module has no query for this).
let initialized = false;

function asPromise<T>(getter: (cb: (value: T) => void) => void): Promise<T> {
  return new Promise((resolve) => getter(resolve));
}

// The SDK builds event posts as <tagServer>/e/<tenantId> literally -- it never inserts this
// itself. The stored config value stays the plain base URL; this is applied at the setter.
function mobileTagServer(value: string): string {
  let base = value.trim().replace(/\/+$/, '').replace(/(?:\/t\/mobile)+$/i, '');
  if (base && !/^https?:\/\//i.test(base)) base = `https://${base}`;
  return base ? `${base}/t/mobile` : base;
}

export const CI360SDK = {
  isInitialized(): boolean {
    return initialized;
  },

  async initialize(tenantId: string, appId: string, tagServer: string): Promise<boolean> {
    // initialize() is a no-op once the SDK is already initialized, so setters made after that
    // point never rebuild its networking layer -- shutdown first so a switch actually takes.
    if (initialized) Ci360.shutdown();
    Ci360.setTenantId(tenantId);
    Ci360.setTagServer(mobileTagServer(tagServer));
    Ci360.setAppId(appId);
    Ci360.setAppVersionAndInitSDK(APP_VERSION);
    initialized = true;
    logEvent('success', 'CI 360', `Initialize called: tenant=${tenantId} appId=${appId} tagServer=${tagServer}`);
    return true;
  },

  shutdown(): void {
    if (initialized) Ci360.shutdown();
    initialized = false;
    logEvent('success', 'CI 360', 'SDK shut down');
  },

  resetDeviceId(): void {
    Ci360.resetDeviceID();
    logEvent('success', 'CI 360', 'Device ID reset');
  },

  async identify(type: string, value: string): Promise<boolean> {
    const ok = await Ci360.identity(value, type);
    logEvent(ok ? 'success' : 'error', 'Profile', `identity(${type}=${value}) -> ${ok}`);
    return ok;
  },

  async detachIdentity(options: {
    reinitialize?: boolean;
    tenantId?: string;
    appId?: string;
    tagServer?: string;
  } = {}): Promise<boolean> {
    const ok = await Ci360.detachIdentity();
    logEvent(ok ? 'success' : 'error', 'CI 360', `detachIdentity() -> ${ok}`);
    if (options.reinitialize && ok) {
      await this.initialize(options.tenantId ?? '', options.appId ?? '', options.tagServer ?? '');
    }
    return ok;
  },

  async newSession(tenantId: string, appId: string, tagServer: string): Promise<boolean> {
    if (initialized) Ci360.shutdown();
    initialized = false;
    return this.initialize(tenantId, appId, tagServer);
  },

  newPage(uri: string): void {
    Ci360.newPage(uri);
    logEvent('info', 'Events', `newPage(${uri})`);
  },

  addAppEvent(eventKey: string, data: Record<string, unknown> | null): void {
    Ci360.addAppEvent(eventKey, data);
    logEvent('info', 'Events', `addAppEvent(${eventKey})`);
  },

  startMonitoringLocation(): void {
    Ci360.startMonitoringLocation();
    logEvent('info', 'Location', 'Started location monitoring');
  },

  disableLocationMonitoring(): void {
    Ci360.disableLocationMonitoring();
    logEvent('info', 'Location', 'Disabled location monitoring');
  },

  registerSpotViewable(spotId: string): void {
    Ci360.registerSpotViewable(spotId);
    logEvent('info', 'Spot Definitions', `registerSpotViewable(${spotId})`);
  },

  registerSpotClicked(spotId: string): void {
    Ci360.registerSpotClicked(spotId);
    logEvent('info', 'Spot Definitions', `registerSpotClicked(${spotId})`);
  },

  async loadSpotData(spotId: string): Promise<string> {
    try {
      const result = await Ci360.loadSpotData(spotId, null);
      logEvent('success', 'Spot Definitions', `loadSpotData(${spotId}) ok`);
      return result;
    } catch (e) {
      logEvent('error', 'Spot Definitions', `loadSpotData(${spotId}) failed: ${String(e)}`);
      throw e;
    }
  },

  tenantId(): Promise<string> {
    return asPromise(Ci360.getTenantID);
  },
  tagServer(): Promise<string> {
    return asPromise(Ci360.getTagServer);
  },
  deviceId(): Promise<string> {
    return asPromise(Ci360.getDeviceID);
  },
  applicationVersion(): Promise<string> {
    return asPromise(Ci360.getApplicationVersion);
  },
  ci360Id(): Promise<string> {
    return asPromise(Ci360.getCi360Id);
  },
  sessionId(): Promise<string> {
    return asPromise(Ci360.getSessionID);
  },
  loadId(): Promise<string> {
    return asPromise(Ci360.getLoadID);
  },
};
