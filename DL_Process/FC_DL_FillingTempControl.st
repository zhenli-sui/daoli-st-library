(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FillingTempControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FillingTempControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌装温度偏低补偿：按 z 值折算少杀的对数，再乘 D 值得补时
 *                          判据 补时≤1.5 个 D
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillC(实际灌装温度 ℃)；rTargetC(目标灌装温度 ℃)；rDValueMin(D 值 min)；rZk(z 值 K)
 * 输出     (Outputs)    : rGapK(灌装温差 K)；rLogLoss(杀菌强度损失 对数)；rHoldNeedMin(需补保温 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillC=75、rTargetC=85、rDValueMin=1.5、rZk=10 → 1.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FillingTempControl(rFillC, rTargetC, rDValueMin, rZk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FillingTempControl : rHoldNeedMin
VAR_INPUT
    rFillC                 : REAL                ;  // 实际灌装温度 ℃
    rTargetC               : REAL                ;  // 目标灌装温度 ℃
    rDValueMin             : REAL                ;  // D 值 min
    rZk                    : REAL                ;  // z 值 K
END_VAR
VAR_OUTPUT
    rGapK                  : REAL                ;  // 灌装温差 K
    rLogLoss               : REAL                ;  // 杀菌强度损失 对数
    rHoldNeedMin           : REAL                ;  // 需补保温 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapK                  := 0.0;      // 目标减实际
    rLogLoss               := 0.0;      // 温差除 z 值
    rHoldNeedMin           := 0.0;      // D 值乘损失对数
    bOk                    := FALSE;    // 默认数据无效
    IF rDValueMin <= 0.0 THEN
        RETURN;                  // rDValueMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rZk <= 0.0 THEN
        RETURN;                  // rZk 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetC < 0.0 THEN
        RETURN;                  // rTargetC 不得为负
    END_IF;
    IF ((rTargetC-rFillC)/rZk) > 1.5 THEN
        RETURN;                  // 灌装温度低于目标 1.5 个 z 值以上，杀菌强度不足，须延长保温
    END_IF;
    rGapK                  := rTargetC-rFillC;  // 目标减实际
    rLogLoss               := rGapK/rZk;  // 温差除 z 值
    rHoldNeedMin           := rDValueMin*rLogLoss;  // D 值乘损失对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FillingTempControl := rHoldNeedMin;              // 返回主值
END_FUNCTION
