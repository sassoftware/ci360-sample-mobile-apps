"use strict";

Object.defineProperty(exports, "__esModule", {
  value: true
});
exports.default = void 0;
var _reactNative = require("react-native");
//
//#*************************************************************************************************************#
//# Application Name: SAS CI360 React Native Demo Application                                                        #
//# File Name: InlineAdView.tsx                                                                                 #
//# File Description: Defines the InlineAdView component for rendering inline advertisements in the application. #
//# Author: SAS Global CX-CI                                                                                    #
//# Date: 31-October-2023
//# Copyright  2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                                   #
//# SPDX-License-Identifier: Apache-2.0                                                                         #
//#*************************************************************************************************************#
//
// import React from 'react';

const ComponentName = 'InlineAdView';
const LINKING_ERROR = `The ${ComponentName} does not seem to be linked`;
const InlineAdView = _reactNative.UIManager.getViewManagerConfig(ComponentName) != null ? (0, _reactNative.requireNativeComponent)(ComponentName) : () => {
  throw new Error(LINKING_ERROR);
};
var _default = exports.default = InlineAdView;
//# sourceMappingURL=InlineAdView.js.map