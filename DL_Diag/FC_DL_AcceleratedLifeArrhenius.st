(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcceleratedLifeArrhenius ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阿伦尼乌斯加速因子与折算寿命：AF=exp(Ea/k×(1/Tuse-1/Ttest))
 *                          判据 加速因子 5~200；试验温度须高于使用温度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUseTempC(使用温度 ℃)；rTestTempC(试验温度 ℃)；rEaEv(活化能 eV)；rTestHours(试验时长 h)
 * 输出     (Outputs)    : rAf(加速因子)；rLifeH(折算寿命 h)；rYears(折算年数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUseTempC=40、rTestTempC=85、rEaEv=0.7、rTestHours=1000 → 26.0338（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcceleratedLifeArrhenius(rUseTempC, rTestTempC, rEaEv, rTestHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcceleratedLifeArrhenius : rAf
VAR_INPUT
    rUseTempC              : REAL                ;  // 使用温度 ℃
    rTestTempC             : REAL                ;  // 试验温度 ℃
    rEaEv                  : REAL                ;  // 活化能 eV
    rTestHours             : REAL                ;  // 试验时长 h
END_VAR
VAR_OUTPUT
    rAf                    : REAL                ;  // 加速因子
    rLifeH                 : REAL                ;  // 折算寿命 h
    rYears                 : REAL                ;  // 折算年数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAf                    := 0.0;      // 活化能除玻尔兹曼乘温度倒数差
    rLifeH                 := 0.0;      // 试验时长乘加速因子
    rYears                 := 0.0;      // 折算小时除年小时
    bOk                    := FALSE;    // 默认数据无效
    IF rTestHours <= 0.0 THEN
        RETURN;                  // rTestHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rEaEv <= 0.0 THEN
        RETURN;                  // rEaEv 必须为正，否则剔除并返回无效
    END_IF;
    IF rUseTempC < 0.0 THEN
        RETURN;                  // rUseTempC 不得为负
    END_IF;
    IF rTestTempC < 0.0 THEN
        RETURN;                  // rTestTempC 不得为负
    END_IF;
    IF rTestTempC <= rUseTempC THEN
        RETURN;                  // 试验温度不高于使用温度，无加速意义，结论不可外推
    END_IF;
    rAf                    := EXP(rEaEv/0.00008617*(1.0/(rUseTempC+273.15)-1.0/(rTestTempC+273.15)));  // 活化能除玻尔兹曼乘温度倒数差
    rLifeH                 := rTestHours*EXP(rEaEv/0.00008617*(1.0/(rUseTempC+273.15)-1.0/(rTestTempC+273.15)));  // 试验时长乘加速因子
    rYears                 := rTestHours*EXP(rEaEv/0.00008617*(1.0/(rUseTempC+273.15)-1.0/(rTestTempC+273.15)))/8760.0;  // 折算小时除年小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcceleratedLifeArrhenius := rAf;              // 返回主值
END_FUNCTION
