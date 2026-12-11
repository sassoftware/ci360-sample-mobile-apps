"use strict";

Object.defineProperty(exports, "__esModule", {
  value: true
});
exports.Constants = exports.AdDelegateEvent = void 0;
Object.defineProperty(exports, "InlineAdView", {
  enumerable: true,
  get: function () {
    return _InlineAdView.default;
  }
});
Object.defineProperty(exports, "InlineAdViewWithLocalResources", {
  enumerable: true,
  get: function () {
    return _InlineAdViewWithLocalResources.default;
  }
});
Object.defineProperty(exports, "InterstitialAdView", {
  enumerable: true,
  get: function () {
    return _InterstitialAdView.default;
  }
});
exports.SASMobileMessagingEvent = void 0;
exports.addAppEvent = addAppEvent;
exports.detachIdentity = detachIdentity;
exports.disableLocationMonitoring = disableLocationMonitoring;
exports.getApplicationVersion = getApplicationVersion;
exports.getCi360Id = getCi360Id;
exports.getDeviceID = getDeviceID;
exports.getLoadID = getLoadID;
exports.getSessionID = getSessionID;
exports.getTagServer = getTagServer;
exports.getTenantID = getTenantID;
exports.handleMobileMessage = handleMobileMessage;
exports.identity = identity;
exports.loadSpotData = loadSpotData;
exports.loadSpotDataWithIds = loadSpotDataWithIds;
exports.newPage = newPage;
exports.registerForMobileMessage = registerForMobileMessage;
exports.registerSpotClicked = registerSpotClicked;
exports.registerSpotClickedWithIds = registerSpotClickedWithIds;
exports.registerSpotViewable = registerSpotViewable;
exports.registerSpotViewableWithIds = registerSpotViewableWithIds;
exports.resetDeviceID = resetDeviceID;
exports.setAppId = setAppId;
exports.setAppVersionAndInitSDK = setAppVersionAndInitSDK;
exports.setApplicationVersion = setApplicationVersion;
exports.setCi360Id = setCi360Id;
exports.setTagServer = setTagServer;
exports.setTenantId = setTenantId;
exports.shutdown = shutdown;
exports.startMonitoringLocation = startMonitoringLocation;
var _NativeMobileSdkReactNative = _interopRequireDefault(require("./NativeMobileSdkReactNative.js"));
var _reactNative = require("react-native");
var _InlineAdView = _interopRequireDefault(require("./views/InlineAdView.js"));
var _InlineAdViewWithLocalResources = _interopRequireDefault(require("./views/InlineAdViewWithLocalResources.js"));
var _InterstitialAdView = _interopRequireDefault(require("./views/InterstitialAdView.js"));
var Constants = _interopRequireWildcard(require("./Constants.js"));
exports.Constants = Constants;
function _interopRequireWildcard(e, t) { if ("function" == typeof WeakMap) var r = new WeakMap(), n = new WeakMap(); return (_interopRequireWildcard = function (e, t) { if (!t && e && e.__esModule) return e; var o, i, f = { __proto__: null, default: e }; if (null === e || "object" != typeof e && "function" != typeof e) return f; if (o = t ? n : r) { if (o.has(e)) return o.get(e); o.set(e, f); } for (const t in e) "default" !== t && {}.hasOwnProperty.call(e, t) && ((i = (o = Object.defineProperty) && Object.getOwnPropertyDescriptor(e, t)) && (i.get || i.set) ? o(f, t, i) : f[t] = e[t]); return f; })(e, t); }
function _interopRequireDefault(e) { return e && e.__esModule ? e : { default: e }; }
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

const nativeString = value => value ?? '';
function setAppVersionAndInitSDK(appVersion) {
  _NativeMobileSdkReactNative.default.setAppVersionAndInitSDK(appVersion);
}
function shutdown() {
  _NativeMobileSdkReactNative.default.shutdown();
}
function newPage(uri) {
  _NativeMobileSdkReactNative.default.newPage(uri);
}
function addAppEvent(eventKey, data) {
  _NativeMobileSdkReactNative.default.addAppEvent(eventKey, data);
}
async function identity(value, type) {
  try {
    const isSuccess = await _NativeMobileSdkReactNative.default.identity(value, type);
    return isSuccess;
  } catch (e) {
    return false;
  }
}
async function detachIdentity() {
  try {
    const isSuccess = await _NativeMobileSdkReactNative.default.detachIdentity();
    return isSuccess;
  } catch (e) {
    return false;
  }
}
function startMonitoringLocation() {
  _NativeMobileSdkReactNative.default.startMonitoringLocation();
}
function disableLocationMonitoring() {
  _NativeMobileSdkReactNative.default.disableLocationMonitoring();
}
function getTenantID(callback) {
  _NativeMobileSdkReactNative.default.getTenantID(tenantID => {
    callback(nativeString(tenantID));
  });
}
function getDeviceID(callback) {
  _NativeMobileSdkReactNative.default.getDeviceID(deviceID => {
    callback(nativeString(deviceID));
  });
}
function getTagServer(callback) {
  _NativeMobileSdkReactNative.default.getTagServer(serverID => {
    callback(nativeString(serverID));
  });
}
function getApplicationVersion(callback) {
  _NativeMobileSdkReactNative.default.getApplicationVersion(appVersion => {
    callback(nativeString(appVersion));
  });
}
function setApplicationVersion(version) {
  _NativeMobileSdkReactNative.default.setApplicationVersion(version);
}
function setTenantId(tenantId) {
  _NativeMobileSdkReactNative.default.setTenantId(tenantId);
}
function setTagServer(tagServer) {
  _NativeMobileSdkReactNative.default.setTagServer(tagServer);
}
function setAppId(appId) {
  _NativeMobileSdkReactNative.default.setAppId(appId);
}
function resetDeviceID() {
  _NativeMobileSdkReactNative.default.resetDeviceID();
}
function registerForMobileMessage(token) {
  _NativeMobileSdkReactNative.default.registerForMobileMessage(token);
}
function handleMobileMessage(data, callback) {
  _NativeMobileSdkReactNative.default.handleMobileMessage(data, isSuccess => {
    callback(isSuccess);
  });
}
async function loadSpotData(spotId, attributes) {
  return _NativeMobileSdkReactNative.default.loadSpotData(spotId, attributes);
}
async function loadSpotDataWithIds(spotId, attributes) {
  return _NativeMobileSdkReactNative.default.loadSpotDataWithIds(spotId, attributes);
}
function setCi360Id(ci360Id) {
  _NativeMobileSdkReactNative.default.setCi360Id(ci360Id);
}
function getCi360Id(callback) {
  _NativeMobileSdkReactNative.default.getCi360Id(ci360Id => {
    callback(nativeString(ci360Id));
  });
}
function registerSpotViewable(spotId) {
  _NativeMobileSdkReactNative.default.registerSpotViewable(spotId);
}
function registerSpotClicked(spotId) {
  _NativeMobileSdkReactNative.default.registerSpotClicked(spotId);
}
function registerSpotViewableWithIds(spotId, taskId, creativeId, recGroup = null, requestId = null) {
  _NativeMobileSdkReactNative.default.registerSpotViewableWithIds(spotId, taskId, creativeId, recGroup, requestId);
}
function registerSpotClickedWithIds(spotId, taskId, creativeId, recGroup = null, requestId = null) {
  _NativeMobileSdkReactNative.default.registerSpotClickedWithIds(spotId, taskId, creativeId, recGroup, requestId);
}
function getSessionID(callback) {
  _NativeMobileSdkReactNative.default.getSessionID(sessionID => {
    callback(nativeString(sessionID));
  });
}
function getLoadID(callback) {
  _NativeMobileSdkReactNative.default.getLoadID(loadID => {
    callback(nativeString(loadID));
  });
}
const SASMobileMessagingEvent = exports.SASMobileMessagingEvent = _reactNative.NativeModules.SASMobileMessagingEvent;
const AdDelegateEvent = exports.AdDelegateEvent = _reactNative.NativeModules.AdDelegateEvent;
//# sourceMappingURL=index.js.map