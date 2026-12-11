import RNFS from 'react-native-fs';
import {Platform} from 'react-native';

// Which Home/Info/Settings modules are enabled -- read from a JSON file an external tool
// pushes into this app's own documents dir (mirrors the Android/iOS/Flutter apps' ModuleConfig).
// Missing or unreadable file means "everything enabled".
export const ALL_MODULES = [
  'home', 'info', 'settings',
  'initialize', 'resetDeviceId', 'disableSdk', 'events', 'debugLog',
  'profile', 'notifications', 'content', 'search', 'diagnostics', 'location',
  'detachIdentity', 'detachReinitialize', 'newSession', 'spotDefinitions',
  'serverEvents', 'serverContent',
];

// Android: the external files dir (adb push-able without root, same target the Kotlin/
// Flutter apps use). iOS: the app's Documents dir via the paired-Mac push script, same as Swift/Flutter.
export function modulesFilePath(): string {
  const dir = Platform.OS === 'android' ? RNFS.ExternalDirectoryPath : RNFS.DocumentDirectoryPath;
  return `${dir}/modules.json`;
}

export async function enabledModules(): Promise<Set<string>> {
  try {
    const exists = await RNFS.exists(modulesFilePath());
    if (!exists) return new Set(ALL_MODULES);
    const raw = await RNFS.readFile(modulesFilePath(), 'utf8');
    const parsed = JSON.parse(raw);
    const list = Array.isArray(parsed.enabled) ? parsed.enabled : null;
    return list ? new Set(list) : new Set(ALL_MODULES);
  } catch {
    return new Set(ALL_MODULES);
  }
}
