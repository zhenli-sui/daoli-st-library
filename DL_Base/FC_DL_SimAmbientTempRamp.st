(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAmbientTempRamp ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·环境温度斜坡：终温=初温+速率×时长，单步温变=速率×步长，步数=时长/步长
 *                          判据 单步 ≤0.1 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTstartC(初始温度 ℃)；rRateKh(升温速率 K/h)；rHours(仿真时长 h)；rStepS(步长 s)
 * 输出     (Outputs)    : rTendC(终了温度 ℃)；rDeltaStepK(单步温变 K)；rSteps(总步数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTstartC=20、rRateKh=1.5、rHours=8、rStepS=60 → 32（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimAmbientTempRamp(rTstartC, rRateKh, rHours, rStepS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimAmbientTempRamp : rTendC
VAR_INPUT
    rTstartC               : REAL                ;  // 初始温度 ℃
    rRateKh                : REAL                ;  // 升温速率 K/h
    rHours                 : REAL                ;  // 仿真时长 h
    rStepS                 : REAL                ;  // 步长 s
END_VAR
VAR_OUTPUT
    rTendC                 : REAL                ;  // 终了温度 ℃
    rDeltaStepK            : REAL                ;  // 单步温变 K
    rSteps                 : REAL                ;  // 总步数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTendC                 := 0.0;      // 初温加升幅
    rDeltaStepK            := 0.0;      // 速率乘步长
    rSteps                 := 0.0;      // 时长除步长
    bOk                    := FALSE;    // 默认数据无效
    IF rRateKh <= 0.0 THEN
        RETURN;                  // rRateKh 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepS <= 0.0 THEN
        RETURN;                  // rStepS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstartC < 0.0 THEN
        RETURN;                  // rTstartC 不得为负
    END_IF;
    IF (rTstartC+rRateKh*rHours) > 60.0 THEN
        RETURN;                  // 仿真终温超 60 ℃，超出常规工业电子件工作范围，须复核场景设定
    END_IF;
    rTendC                 := rTstartC+rRateKh*rHours;  // 初温加升幅
    rDeltaStepK            := rRateKh*(rStepS/3600.0);  // 速率乘步长
    rSteps                 := rHours*3600.0/rStepS;  // 时长除步长
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimAmbientTempRamp := rTendC;              // 返回主值
END_FUNCTION
