import { TurboModule } from 'react-native';
export interface Spec extends TurboModule {
    multiply(a: number, b: number): number;
    setAppVersionAndInitSDK(appVersion: string): void;
    shutdown(): void;
    newPage(uri: string): void;
    addAppEvent(eventKey: string, data: Object | null): void;
    identity(value: string, type: string): Promise<boolean>;
    detachIdentity(): Promise<boolean>;
    startMonitoringLocation(): void;
    disableLocationMonitoring(): void;
    getTenantID(callback: (id: string | null) => void): void;
    getDeviceID(callback: (id: string | null) => void): void;
    getTagServer(callback: (id: string | null) => void): void;
    getApplicationVersion(callback: (version: string | null) => void): void;
    setApplicationVersion(version: string): void;
    setTenantId(tenantId: string): void;
    setTagServer(tagServer: string): void;
    setAppId(appId: string): void;
    resetDeviceID(): void;
    registerForMobileMessage(token: string): void;
    handleMobileMessage(data: Object, callback: (success: boolean) => void): void;
    loadSpotData(spotId: string, attributes: Object | null): Promise<string>;
    loadSpotDataWithIds(spotId: string, attributes: Object | null): Promise<Object>;
    setCi360Id(ci360Id: string): void;
    getCi360Id(callback: (id: string | null) => void): void;
    registerSpotViewable(spotId: string): void;
    registerSpotClicked(spotId: string): void;
    registerSpotViewableWithIds(spotId: string, taskId: string, creativeId: string, recGroup: string | null, requestId: string | null): void;
    registerSpotClickedWithIds(spotId: string, taskId: string, creativeId: string, recGroup: string | null, requestId: string | null): void;
    getSessionID(callback: (id: string | null) => void): void;
    getLoadID(callback: (id: string | null) => void): void;
}
declare const _default: Spec;
export default _default;
//# sourceMappingURL=NativeMobileSdkReactNative.d.ts.map