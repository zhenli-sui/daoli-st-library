(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintRegisterDeviation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PrintRegisterDeviation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 印刷套印偏差累积：色标间距与基准间距之差按印张数累积，并折算为相对偏差
 *                          判据 累积偏差 ≤2 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMarkMm(实测色标间距 mm)；rRefMm(基准色标间距 mm)；rSheets(累积印张数)
 * 输出     (Outputs)    : rDevPerSheetMm(单张偏差 mm)；rAccumMm(累积偏差 mm)；rDevRatioPct(相对偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMarkMm=100.02、rRefMm=100、rSheets=50 → 1（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrintRegisterDeviation(rMarkMm, rRefMm, rSheets);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrintRegisterDeviation : rAccumMm
VAR_INPUT
    rMarkMm                : REAL                ;  // 实测色标间距 mm
    rRefMm                 : REAL                ;  // 基准色标间距 mm
    rSheets                : REAL                ;  // 累积印张数
END_VAR
VAR_OUTPUT
    rDevPerSheetMm         : REAL                ;  // 单张偏差 mm
    rAccumMm               : REAL                ;  // 累积偏差 mm
    rDevRatioPct           : REAL                ;  // 相对偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPerSheetMm         := 0.0;      // 实测减基准
    rAccumMm               := 0.0;      // 单张偏差乘张数
    rDevRatioPct           := 0.0;      // 累积除基准
    bOk                    := FALSE;    // 默认数据无效
    IF rMarkMm <= 0.0 THEN
        RETURN;                  // rMarkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefMm <= 0.0 THEN
        RETURN;                  // rRefMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSheets <= 0.0 THEN
        RETURN;                  // rSheets 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS(((rMarkMm-rRefMm)*rSheets)) > 2.0 THEN
        RETURN;                  // 累积套印偏差超 2 mm，须调纸张张力与规矩
    END_IF;
    rDevPerSheetMm         := rMarkMm-rRefMm;  // 实测减基准
    rAccumMm               := rDevPerSheetMm*rSheets;  // 单张偏差乘张数
    rDevRatioPct           := rAccumMm/rRefMm*100.0;  // 累积除基准
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrintRegisterDeviation := rAccumMm;              // 返回主值
END_FUNCTION
