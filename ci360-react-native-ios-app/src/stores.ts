import AsyncStorage from '@react-native-async-storage/async-storage';

const TENANT_KEY = 'ci360.tenantConfig';

export type TenantConfig = {
  tenantId: string;
  appId: string;
  tagServer: string;
};

const DEFAULT_TENANT: TenantConfig = { tenantId: '', appId: '', tagServer: '' };

export async function loadTenantConfig(): Promise<TenantConfig> {
  try {
    const raw = await AsyncStorage.getItem(TENANT_KEY);
    if (!raw) return DEFAULT_TENANT;
    return { ...DEFAULT_TENANT, ...JSON.parse(raw) };
  } catch {
    return DEFAULT_TENANT;
  }
}

export async function saveTenantConfig(config: TenantConfig): Promise<void> {
  await AsyncStorage.setItem(TENANT_KEY, JSON.stringify(config));
}
