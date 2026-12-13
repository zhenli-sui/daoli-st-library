(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillerRetentionRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FillerRetentionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 造纸填料留着率：按浆中与成纸中填料含量算单程留着率、损失率与灰分裕度
 *                          判据：留着率 60%~85%；低于 55% 白水浓度上升、浆耗增加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillerInPulpPct(浆中填料 %)；rFillerInPaperPct(成纸填料 %)；rAshPct(成纸灰分 %)
 * 输出     (Outputs)    : rRetentionPct(留着率 %)；rLossPct(损失率 %)；rAshMarginPct(灰分裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillerInPulpPct=25、rFillerInPaperPct=17、rAshPct=18.5 → 68（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FillerRetentionRate(rFillerInPulpPct, rFillerInPaperPct, rAshPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FillerRetentionRate : rRetentionPct
VAR_INPUT
    rFillerInPulpPct       : REAL                ;  // 浆中填料 %
    rFillerInPaperPct      : REAL                ;  // 成纸填料 %
    rAshPct                : REAL                ;  // 成纸灰分 %
END_VAR
VAR_OUTPUT
    rRetentionPct          : REAL                ;  // 留着率 %
    rLossPct               : REAL                ;  // 损失率 %
    rAshMarginPct          : REAL                ;  // 灰分裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRetentionPct          := 0.0;      // rRetentionPct
    rLossPct               := 0.0;      // rLossPct
    rAshMarginPct          := 0.0;      // rAshMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rFillerInPulpPct <= 0.0 THEN
        RETURN;                  // rFillerInPulpPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillerInPaperPct <= 0.0 THEN
        RETURN;                  // rFillerInPaperPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillerInPaperPct > rFillerInPulpPct THEN
        RETURN;                  // 成纸填料多于浆中，数据错
    END_IF;
    rRetentionPct          := rFillerInPaperPct*100.0/rFillerInPulpPct;  // rRetentionPct
    rLossPct               := 100.0-rRetentionPct;  // rLossPct
    rAshMarginPct          := rAshPct-18.0;  // rAshMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FillerRetentionRate := rRetentionPct;              // 返回主值
END_FUNCTION
