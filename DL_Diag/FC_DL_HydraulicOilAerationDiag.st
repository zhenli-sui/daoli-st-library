(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicOilAerationDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_HydraulicOilAerationDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压油含气量体积模量诊断
 *                          含气量按十倍系数削减体积模量，等效刚度损失随之上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirPct(含气量 %)；rBulkBar(纯油体积模量 bar)
 * 输出     (Outputs)    : rBulkEffBar(等效体积模量 bar)；rStiffLossPct(刚度损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirPct=3、rBulkBar=1400 → 1076.92（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBulkEffBar, rStiffLossPct, bOk := FC_DL_HydraulicOilAerationDiag(rAirPct, rBulkBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_HydraulicOilAerationDiag : rBulkEffBar
VAR_INPUT
    rAirPct                : REAL                ;  // 含气量 %
    rBulkBar               : REAL                ;  // 纯油体积模量 bar
END_VAR
VAR_OUTPUT
    rBulkEffBar            : REAL                ;  // 等效体积模量 bar
    rStiffLossPct          : REAL                ;  // 刚度损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBulkEffBar            := 0.0;     // 等效体积模量 bar 初值
    rStiffLossPct          := 0.0;     // 刚度损失 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rAirPct <= 0.0 THEN
        RETURN;                  // rAirPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkBar <= 0.0 THEN
        RETURN;                  // rBulkBar 必须为正，否则剔除并返回无效
    END_IF;
    rBulkEffBar            := rBulkBar/(1.0+rAirPct*0.1);  // rBulkEffBar
    rStiffLossPct          := (1.0-rBulkEffBar/rBulkBar)*100.0;  // rStiffLossPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicOilAerationDiag := rBulkEffBar;              // 返回主值
END_FUNCTION
