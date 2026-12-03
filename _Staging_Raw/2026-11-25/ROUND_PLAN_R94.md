# ROUND_PLAN_R94（2026-11-25 第 7 轮 · 冲刺判定：276 > 7×38=266 → 非冲刺，复杂上限 12）

| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |
|---|---|---|---|---|---|---|---|---|
| 1 | FC_DL_ReExtractionFactorCalc | DL_Process | FC_DL_ | 分配比D与单级萃取率E计算（E=D/(D+O/A)） | DLF-A-REEXT | C2 | 1 | 简单 |
| 2 | FC_DL_ReTheoreticalStagesCalc | DL_Process | FC_DL_ | 逆流萃取Kremser理论级数 | DLF-A-REEXT | C3 | 1 | 复杂 |
| 3 | FC_DL_ReSaponificationRateCalc | DL_Process | FC_DL_ | 皂化率=实际皂化碱/理论碱 | DLF-A-REEXT | C2 | 1 | 简单 |
| 4 | FC_DL_ReOrganicLoadingCalc | DL_Process | FC_DL_ | 有机相稀土负载 g/L | DLF-A-REEXT | C2 | 1 | 简单 |
| 5 | FC_DL_RePhaseRatioCalc | DL_Process | FC_DL_ | 相比O/A与总流量核算 | DLF-A-REEXT | C2 | 1 | 简单 |
| 6 | FC_DL_ReStageEfficiencyCalc | DL_Process | FC_DL_ | 单级萃取效率（实际/平衡） | DLF-A-REEXT | C2 | 1 | 简单 |
| 7 | FC_DL_ReStripAcidDosageCalc | DL_Process | FC_DL_ | 反萃酸耗当量法 | DLF-A-REEXT | C2 | 1 | 简单 |
| 8 | FC_DL_ReWashRatioCalc | DL_Process | FC_DL_ | 洗涤液配比与洗涤级数 | DLF-A-REEXT | C2 | 1 | 简单 |
| 9 | FC_DL_ReProductPurityCalc | DL_Process | FC_DL_ | 产品纯度与杂质扣减 | DLF-A-REEXT | C2 | 1 | 简单 |
| 10 | FB_DL_ReMixerSettlerSeq | DL_Process | FB_DL_ | 混合澄清槽多级串级状态机 | DLF-A-REEXT | C4 | 1 | 复杂 |
| 11 | FC_DL_CathodeLiExcessCalc | DL_Process | FC_DL_ | 锂配比Li/M摩尔比与过量率 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 12 | FC_DL_CathodeSinterSoakCalc | DL_Process | FC_DL_ | 烧结保温时间（扩散长度） | DLF-B-CATHODE | C2 | 2 | 简单 |
| 13 | FC_DL_CathodeO2PartialPressureCalc | DL_Process | FC_DL_ | 氧分压由O2浓度与总压计算 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 14 | FC_DL_CathodeSaggerLoadCalc | DL_Process | FC_DL_ | 匣钵装载量与层数 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 15 | FC_DL_CathodeMillThroughputCalc | DL_Process | FC_DL_ | 粉碎分级产能 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 16 | FC_DL_CathodeTapDensityCalc | DL_Process | FC_DL_ | 振实密度 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 17 | FC_DL_CathodeMoistureSpecCalc | DL_Process | FC_DL_ | 水分限值与干燥时间 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 18 | FC_DL_CathodeCapacityFadeCalc | DL_Process | FC_DL_ | 容量衰减随循环数 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 19 | FC_DL_CathodeD50TargetCalc | DL_Process | FC_DL_ | 目标D50与分级轮转速 | DLF-B-CATHODE | C2 | 2 | 简单 |
| 20 | FB_DL_CathodeKilnZoneSeq | DL_Process | FB_DL_ | 辊道窑多温区升温曲线执行状态机 | DLF-B-CATHODE | C4 | 2 | 复杂 |
| 21 | FC_DL_WebGuideOffsetCalc | DL_Motion | FC_DL_ | 纠偏偏移量（边缘/中心模式） | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 22 | FC_DL_WebGuideCamberCalc | DL_Motion | FC_DL_ | 卷材镰刀弯曲率 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 23 | FC_DL_WebTensionFromDancerCalc | DL_Motion | FC_DL_ | 浮辊位置换算张力 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 24 | FC_DL_WebSagCalc | DL_Motion | FC_DL_ | 卷材跨距垂度 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 25 | FC_DL_WebGuideDeadbandCalc | DL_Motion | FC_DL_ | 随速度缩放的纠偏死区 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 26 | FC_DL_WebRewindTaperCalc | DL_Motion | FC_DL_ | 收卷锥度张力设定 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 27 | FC_DL_WebAccumulatorCapacityCalc | DL_Motion | FC_DL_ | 储料架容量与缓冲时间 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 28 | FC_DL_WebGuideRateLimitCalc | DL_Motion | FC_DL_ | 纠偏执行速率限幅 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 29 | FC_DL_WebSlitWidthCalc | DL_Motion | FC_DL_ | 分切宽度与边料量 | DLF-C-WEBGUIDE | C2 | 3 | 简单 |
| 30 | FB_DL_WebGuideEpcSeq | DL_Motion | FB_DL_ | EPC纠偏闭环状态机 | DLF-C-WEBGUIDE | C4 | 3 | 复杂 |
| 31 | FC_DL_PipeInsulationLossCalc | DL_Base | FC_DL_ | 圆筒管道保温散热损失 | DLF-D-INSUL | C2 | 4 | 简单 |
| 32 | FC_DL_InsulationCriticalRadiusCalc | DL_Base | FC_DL_ | 临界保温半径 | DLF-D-INSUL | C2 | 4 | 简单 |
| 33 | FC_DL_FlatWallHeatLossCalc | DL_Base | FC_DL_ | 平壁复合导热散热 | DLF-D-INSUL | C2 | 4 | 简单 |
| 34 | FC_DL_SurfaceConvectionCalc | DL_Base | FC_DL_ | 表面自然/强制对流换热系数 | DLF-D-INSUL | C2 | 4 | 简单 |
| 35 | FC_DL_InsulationThicknessCalc | DL_Base | FC_DL_ | 按允许热损反求保温层厚度 | DLF-D-INSUL | C3 | 4 | 复杂 |
| 36 | FC_DL_TankHeatLossCalc | DL_Base | FC_DL_ | 立式储罐散热 | DLF-D-INSUL | C2 | 4 | 简单 |
| 37 | FC_DL_HeatTracePowerCalc | DL_Base | FC_DL_ | 电伴热功率需求 | DLF-D-INSUL | C2 | 4 | 简单 |
| 38 | FC_DL_ThermalBridgeFactorCalc | DL_Base | FC_DL_ | 热桥线性修正系数 | DLF-D-INSUL | C2 | 4 | 简单 |
| 39 | FC_DL_DewPointSurfaceRiskCalc | DL_Base | FC_DL_ | 表面结露风险判定 | DLF-D-INSUL | C2 | 4 | 简单 |
| 40 | FB_DL_HeatTraceCtrlSeq | DL_Base | FB_DL_ | 电伴热温控状态机 | DLF-D-INSUL | C4 | 4 | 复杂 |

**合计**：40 件 = 复杂 6（C4×4 + C3×2）+ 简单 34（C2）。简单占比 85.0%，满足 ≥28 铁律。

**真空域证据**（全库名称检索，0 命中）：Mixer/Settler=0、Cathode=0、Guide/Lateral/Camber/Rewind=0、Insulation=0。

**规划期语义驳回**：无（四族关键词全库饱和度为 0，无撞名）。已避让近邻件：`FC_DL_SinterShrinkageCalc`/`FB_DL_SinterFurnaceRampCtrl`（锂电族改走 Cathode 前缀，语义为配比/气氛/装载，非收缩率）、`FB_DL_WindingAlignEdge`/`FB_DL_EdgeTrimTraverse`（纠偏族改走 WebGuide 前缀，语义为 EPC 闭环，非边缘对中单点）、`FC_DL_HeatExchangerLmtd`（保温族为圆筒/平壁导热，非换热器 LMTD）。

**修复名额**：0（非当日首轮，铁律 1）。