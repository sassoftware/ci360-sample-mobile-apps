"use strict";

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
import { requireNativeComponent, UIManager } from 'react-native';
const ComponentName = 'InlineAdView';
const LINKING_ERROR = `The ${ComponentName} does not seem to be linked`;
const InlineAdView = UIManager.getViewManagerConfig(ComponentName) != null ? requireNativeComponent(ComponentName) : () => {
  throw new Error(LINKING_ERROR);
};
export default InlineAdView;
//# sourceMappingURL=InlineAdView.js.map