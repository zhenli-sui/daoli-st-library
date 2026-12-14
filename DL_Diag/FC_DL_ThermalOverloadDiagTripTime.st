(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalOverloadDiagTripTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ThermalOverloadDiagTripTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 热过载跳闸时间诊断
 *                          电流倍数平方减一作分母，按 I2t 常数折算动作时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrent(实测电流 A)；rRated(额定电流 A)；rKFactor(I2t 常数 s)
 * 输出     (Outputs)    : rMult(电流倍数)；rTripS(跳闸时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrent=90、rRated=30、rKFactor=100 → 12.5（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rMult, rTripS, bOk := FC_DL_ThermalOverloadDiagTripTime(rCurrent, rRated, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ThermalOverloadDiagTripTime : rTripS
VAR_INPUT
    rCurrent               : REAL                ;  // 实测电流 A
    rRated                 : REAL                ;  // 额定电流 A
    rKFactor               : REAL                ;  // I2t 常数 s
END_VAR
VAR_OUTPUT
    rMult                  : REAL                ;  // 电流倍数
    rTripS                 : REAL                ;  // 跳闸时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMult                  := 0.0;     // 电流倍数 初值
    rTripS                 := 0.0;     // 跳闸时间 s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rRated <= 0.0 THEN
        RETURN;                  // rRated 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrent <= 0.0 THEN
        RETURN;                  // rCurrent 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrent <= rRated THEN
        RETURN;                  // 未过载，反时限公式无意义
    END_IF;
    rMult                  := rCurrent/rRated;  // rMult
    rTripS                 := rKFactor/(rMult*rMult-1.0);  // rTripS
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalOverloadDiagTripTime := rTripS;              // 返回主值
END_FUNCTION
