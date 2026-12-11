"use strict";

Object.defineProperty(exports, "__esModule", {
  value: true
});
exports.default = void 0;
var _reactNative = require("react-native");
//
//#*************************************************************************************************************#
//# Application Name: SAS CI360 React Native Demo Application                                                        #
//# File Name: InlineAdViewWithLocalResources.tsx                                                                #
//# File Description: React Native component for rendering inline ads with local resources.                     #
//# Author: SAS Global CX-CI                                                                                    #
//# Date: 31-October-2023
//# Copyright  2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                                   #
//# SPDX-License-Identifier: Apache-2.0                                                                         #
//#*************************************************************************************************************#
//

const ComponentName = 'InlineAdViewWithLocalResources';
const LINKING_ERROR = `The ${ComponentName} does not seem to be linked`;
const InlineAdViewWithLocalResources = _reactNative.UIManager.getViewManagerConfig(ComponentName) != null ? (0, _reactNative.requireNativeComponent)(ComponentName) : () => {
  throw new Error(LINKING_ERROR);
};
var _default = exports.default = InlineAdViewWithLocalResources;
//# sourceMappingURL=InlineAdViewWithLocalResources.js.map