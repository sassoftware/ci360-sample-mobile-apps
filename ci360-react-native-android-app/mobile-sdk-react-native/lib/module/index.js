"use strict";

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
import NativeMobileSdkReactNative from "./NativeMobileSdkReactNative.js";
import { NativeModules } from 'react-native';
import InlineAdView from "./views/InlineAdView.js";
import InlineAdViewWithLocalResources from "./views/InlineAdViewWithLocalResources.js";
import InterstitialAdView from "./views/InterstitialAdView.js";
import * as Constants from "./Constants.js";
const nativeString = value => value ?? '';
export function setAppVersionAndInitSDK(appVersion) {
  NativeMobileSdkReactNative.setAppVersionAndInitSDK(appVersion);
}
export function shutdown() {
  NativeMobileSdkReactNative.shutdown();
}
export function newPage(uri) {
  NativeMobileSdkReactNative.newPage(uri);
}
export function addAppEvent(eventKey, data) {
  NativeMobileSdkReactNative.addAppEvent(eventKey, data);
}
export async function identity(value, type) {
  try {
    const isSuccess = await NativeMobileSdkReactNative.identity(value, type);
    return isSuccess;
  } catch (e) {
    return false;
  }
}
export async function detachIdentity() {
  try {
    const isSuccess = await NativeMobileSdkReactNative.detachIdentity();
    return isSuccess;
  } catch (e) {
    return false;
  }
}
export function startMonitoringLocation() {
  NativeMobileSdkReactNative.startMonitoringLocation();
}
export function disableLocationMonitoring() {
  NativeMobileSdkReactNative.disableLocationMonitoring();
}
export function getTenantID(callback) {
  NativeMobileSdkReactNative.getTenantID(tenantID => {
    callback(nativeString(tenantID));
  });
}
export function getDeviceID(callback) {
  NativeMobileSdkReactNative.getDeviceID(deviceID => {
    callback(nativeString(deviceID));
  });
}
export function getTagServer(callback) {
  NativeMobileSdkReactNative.getTagServer(serverID => {
    callback(nativeString(serverID));
  });
}
export function getApplicationVersion(callback) {
  NativeMobileSdkReactNative.getApplicationVersion(appVersion => {
    callback(nativeString(appVersion));
  });
}
export function setApplicationVersion(version) {
  NativeMobileSdkReactNative.setApplicationVersion(version);
}
export function setTenantId(tenantId) {
  NativeMobileSdkReactNative.setTenantId(tenantId);
}
export function setTagServer(tagServer) {
  NativeMobileSdkReactNative.setTagServer(tagServer);
}
export function setAppId(appId) {
  NativeMobileSdkReactNative.setAppId(appId);
}
export function resetDeviceID() {
  NativeMobileSdkReactNative.resetDeviceID();
}
export function registerForMobileMessage(token) {
  NativeMobileSdkReactNative.registerForMobileMessage(token);
}
export function handleMobileMessage(data, callback) {
  NativeMobileSdkReactNative.handleMobileMessage(data, isSuccess => {
    callback(isSuccess);
  });
}
export async function loadSpotData(spotId, attributes) {
  return NativeMobileSdkReactNative.loadSpotData(spotId, attributes);
}
export async function loadSpotDataWithIds(spotId, attributes) {
  return NativeMobileSdkReactNative.loadSpotDataWithIds(spotId, attributes);
}
export function setCi360Id(ci360Id) {
  NativeMobileSdkReactNative.setCi360Id(ci360Id);
}
export function getCi360Id(callback) {
  NativeMobileSdkReactNative.getCi360Id(ci360Id => {
    callback(nativeString(ci360Id));
  });
}
export function registerSpotViewable(spotId) {
  NativeMobileSdkReactNative.registerSpotViewable(spotId);
}
export function registerSpotClicked(spotId) {
  NativeMobileSdkReactNative.registerSpotClicked(spotId);
}
export function registerSpotViewableWithIds(spotId, taskId, creativeId, recGroup = null, requestId = null) {
  NativeMobileSdkReactNative.registerSpotViewableWithIds(spotId, taskId, creativeId, recGroup, requestId);
}
export function registerSpotClickedWithIds(spotId, taskId, creativeId, recGroup = null, requestId = null) {
  NativeMobileSdkReactNative.registerSpotClickedWithIds(spotId, taskId, creativeId, recGroup, requestId);
}
export function getSessionID(callback) {
  NativeMobileSdkReactNative.getSessionID(sessionID => {
    callback(nativeString(sessionID));
  });
}
export function getLoadID(callback) {
  NativeMobileSdkReactNative.getLoadID(loadID => {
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
//# sourceMappingURL=index.js.map