"use strict";

Object.defineProperty(exports, "__esModule", {
  value: true
});
exports.TYPE_INTERSTITIAL_AD = exports.TYPE_INLINE_AD = exports.REGISTER_DEVICE_TOKEN = exports.MESSAGE_OPENED = exports.MESSAGE_NOTIFICATION_LINK_RECEIVED = exports.MESSAGE_DISMISSED = exports.IDENTITY_TYPE_LOGIN = exports.IDENTITY_TYPE_EMAIL = exports.IDENTITY_TYPE_CUSTOMER_ID = exports.AD_WILL_RESIZE = exports.AD_WILL_EXPAND = exports.AD_WILL_CLOSE = exports.AD_WILL_BEGIN_ACTION = exports.AD_RESIZE_FINISHED = exports.AD_LOAD_FAILED = exports.AD_LOADED = exports.AD_EXPAND_FINISHED = exports.AD_DEFAULT_LOADED = exports.AD_CLOSED = exports.AD_ACTION_FINISHED = void 0;
//
//#*************************************************************************************************************#
//# Application Name: SAS CI360 React Native Demo Application                                                        #
//# File Name: Constants.tsx                                                                                    #
//# File Description: Defines global app-level constants for ads, identity types, and mobile message events.   #
//# Author: SAS Global CX-CI                                                                                    #
//# Date: 31-October-2023
//# Copyright  2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                                   #
//# SPDX-License-Identifier: Apache-2.0                                                                         #
//#*************************************************************************************************************#
//
const TYPE_INLINE_AD = exports.TYPE_INLINE_AD = 'InlineAd';
const TYPE_INTERSTITIAL_AD = exports.TYPE_INTERSTITIAL_AD = 'InterstitialAd';

//These are used in identity function.
const IDENTITY_TYPE_EMAIL = exports.IDENTITY_TYPE_EMAIL = 'email_id';
const IDENTITY_TYPE_LOGIN = exports.IDENTITY_TYPE_LOGIN = 'login_id';
const IDENTITY_TYPE_CUSTOMER_ID = exports.IDENTITY_TYPE_CUSTOMER_ID = 'customer_id';

// These are used in inline/interstitial ad view's delegate methods
const AD_LOADED = exports.AD_LOADED = 'onAdLoaded';
const AD_DEFAULT_LOADED = exports.AD_DEFAULT_LOADED = 'onAdDefaultLoaded';
const AD_LOAD_FAILED = exports.AD_LOAD_FAILED = 'onAdLoadFailed';
const AD_WILL_BEGIN_ACTION = exports.AD_WILL_BEGIN_ACTION = 'onAdWillBeginAction';
const AD_ACTION_FINISHED = exports.AD_ACTION_FINISHED = 'onAdActionFinished';
const AD_WILL_RESIZE = exports.AD_WILL_RESIZE = 'onAdWillResize';
const AD_RESIZE_FINISHED = exports.AD_RESIZE_FINISHED = 'onAdResizeFinished';
const AD_WILL_EXPAND = exports.AD_WILL_EXPAND = 'onAdWillExpand';
const AD_EXPAND_FINISHED = exports.AD_EXPAND_FINISHED = 'onAdExpandFinished';
const AD_WILL_CLOSE = exports.AD_WILL_CLOSE = 'onAdWillClose';
const AD_CLOSED = exports.AD_CLOSED = 'onAdClosed';

// These are used in mobile message methods
const MESSAGE_OPENED = exports.MESSAGE_OPENED = 'onMessageOpened';
const MESSAGE_DISMISSED = exports.MESSAGE_DISMISSED = 'onMessageDismissed';
const MESSAGE_NOTIFICATION_LINK_RECEIVED = exports.MESSAGE_NOTIFICATION_LINK_RECEIVED = 'onNotificationLinkReceived';
const REGISTER_DEVICE_TOKEN = exports.REGISTER_DEVICE_TOKEN = 'onRegisterDeviceToken';
//# sourceMappingURL=Constants.js.map