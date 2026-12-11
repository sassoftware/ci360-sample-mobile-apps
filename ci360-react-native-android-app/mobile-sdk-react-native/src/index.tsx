//
//#*************************************************************************************************************#
//# Application Name: SAS CI360 React Native Demo Application                                                        #
//# File Name: index.tsx                                                                                        #
//# File Description: Exports SDK functions and components for mobile messaging, location monitoring, spot tracking, and ad management. #
//# Author: SAS Global CX-CI                                                                                    #
//# Date: 31-October-2023
//# Copyright  2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                                   #
//# SPDX-License-Identifier: Apache-2.0                                                                         #
//#*************************************************************************************************************#
//
import NativeMobileSdkReactNative from './NativeMobileSdkReactNative';
import { NativeModules } from 'react-native';
import InlineAdView from './views/InlineAdView';
import InlineAdViewWithLocalResources from './views/InlineAdViewWithLocalResources';
import InterstitialAdView from './views/InterstitialAdView';
import * as Constants from './Constants';

const nativeString = (value: string | null | undefined): string => value ?? '';

export function setAppVersionAndInitSDK(appVersion: string): void {
  NativeMobileSdkReactNative.setAppVersionAndInitSDK(appVersion);
}

export function shutdown(): void {
  NativeMobileSdkReactNative.shutdown();
}

export function newPage(uri: string): void {
  NativeMobileSdkReactNative.newPage(uri);
}

export function addAppEvent(eventKey: string, data: Object | null): void {
  NativeMobileSdkReactNative.addAppEvent(eventKey, data);
}

export async function identity(value: string, type: string): Promise<boolean> {
  try {
    const isSuccess: boolean = await NativeMobileSdkReactNative.identity(
      value,
      type
    );
    return isSuccess;
  } catch (e) {
    return false;
  }
}

export async function detachIdentity(): Promise<boolean> {
  try {
    const isSuccess = await NativeMobileSdkReactNative.detachIdentity();
    return isSuccess;
  } catch (e) {
    return false;
  }
}

export function startMonitoringLocation(): void {
  NativeMobileSdkReactNative.startMonitoringLocation();
}

export function disableLocationMonitoring(): void {
  NativeMobileSdkReactNative.disableLocationMonitoring();
}

export function getTenantID(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getTenantID((tenantID) => {
    callback(nativeString(tenantID));
  });
}

export function getDeviceID(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getDeviceID((deviceID) => {
    callback(nativeString(deviceID));
  });
}

export function getTagServer(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getTagServer((serverID) => {
    callback(nativeString(serverID));
  });
}

export function getApplicationVersion(
  callback: (version: string) => void
): void {
  NativeMobileSdkReactNative.getApplicationVersion((appVersion) => {
    callback(nativeString(appVersion));
  });
}

export function setApplicationVersion(version: string): void {
  NativeMobileSdkReactNative.setApplicationVersion(version);
}

export function setTenantId(tenantId: string): void {
  NativeMobileSdkReactNative.setTenantId(tenantId);
}

export function setTagServer(tagServer: string): void {
  NativeMobileSdkReactNative.setTagServer(tagServer);
}

export function setAppId(appId: string): void {
  NativeMobileSdkReactNative.setAppId(appId);
}

export function resetDeviceID(): void {
  NativeMobileSdkReactNative.resetDeviceID();
}

export function registerForMobileMessage(token: string): void {
  NativeMobileSdkReactNative.registerForMobileMessage(token);
}

export function handleMobileMessage(
  data: Object,
  callback: (success: boolean) => void
): void {
  NativeMobileSdkReactNative.handleMobileMessage(data, (isSuccess: boolean) => {
    callback(isSuccess);
  });
}

export async function loadSpotData(
  spotId: string,
  attributes: Object | null
): Promise<string> {
  return NativeMobileSdkReactNative.loadSpotData(spotId, attributes);
}

export async function loadSpotDataWithIds(
  spotId: string,
  attributes: Object | null
): Promise<Object> {
  return NativeMobileSdkReactNative.loadSpotDataWithIds(spotId, attributes);
}

export function setCi360Id(ci360Id: string): void {
  NativeMobileSdkReactNative.setCi360Id(ci360Id);
}

export function getCi360Id(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getCi360Id((ci360Id) => {
    callback(nativeString(ci360Id));
  });
}

export function registerSpotViewable(spotId: string): void {
  NativeMobileSdkReactNative.registerSpotViewable(spotId);
}

export function registerSpotClicked(spotId: string): void {
  NativeMobileSdkReactNative.registerSpotClicked(spotId);
}

export function registerSpotViewableWithIds(
  spotId: string,
  taskId: string,
  creativeId: string,
  recGroup: string | null = null,
  requestId: string | null = null
): void {
  NativeMobileSdkReactNative.registerSpotViewableWithIds(
    spotId,
    taskId,
    creativeId,
    recGroup,
    requestId
  );
}

export function registerSpotClickedWithIds(
  spotId: string,
  taskId: string,
  creativeId: string,
  recGroup: string | null = null,
  requestId: string | null = null
): void {
  NativeMobileSdkReactNative.registerSpotClickedWithIds(
    spotId,
    taskId,
    creativeId,
    recGroup,
    requestId
  );
}

export function getSessionID(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getSessionID((sessionID) => {
    callback(nativeString(sessionID));
  });
}

export function getLoadID(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getLoadID((loadID) => {
    callback(nativeString(loadID));
  });
}

export { InlineAdView };
export { InlineAdViewWithLocalResources };
export { InterstitialAdView };
const SASMobileMessagingEvent = NativeModules.SASMobileMessagingEvent;
const AdDelegateEvent = NativeModules.AdDelegateEvent;
export { SASMobileMessagingEvent, AdDelegateEvent };
export { Constants };
