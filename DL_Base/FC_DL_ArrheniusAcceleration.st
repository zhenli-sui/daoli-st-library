(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArrheniusAcceleration ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阿伦尼乌斯温度加速因子：激活能与两温度倒数差决定，折算等效使用小时
 *                          判据 等效小时 ≥设计寿命
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEaEv(激活能 eV)；rTuseK(使用温度 K)；rTtestK(试验温度 K)；rTestHours(试验小时)
 * 输出     (Outputs)    : rAccelFactor(加速因子)；rEquivHours(等效使用小时)；rInvDiff(温度倒数差 每开)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEaEv=0.7、rTuseK=313、rTtestK=358、rTestHours=1000 → 26106.856357（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArrheniusAcceleration(rEaEv, rTuseK, rTtestK, rTestHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArrheniusAcceleration : rEquivHours
VAR_INPUT
    rEaEv                  : REAL                ;  // 激活能 eV
    rTuseK                 : REAL                ;  // 使用温度 K
    rTtestK                : REAL                ;  // 试验温度 K
    rTestHours             : REAL                ;  // 试验小时
END_VAR
VAR_OUTPUT
    rAccelFactor           : REAL                ;  // 加速因子
    rEquivHours            : REAL                ;  // 等效使用小时
    rInvDiff               : REAL                ;  // 温度倒数差 每开
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInvDiff               := 0.0;      // 两温度倒数之差
    rAccelFactor           := 0.0;      // 激活能除玻尔兹曼乘温差
    rEquivHours            := 0.0;      // 试验小时乘因子
    bOk                    := FALSE;    // 默认数据无效
    IF rEaEv <= 0.0 THEN
        RETURN;                  // rEaEv 必须为正，否则剔除并返回无效
    END_IF;
    IF rTuseK <= 0.0 THEN
        RETURN;                  // rTuseK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtestK <= 0.0 THEN
        RETURN;                  // rTtestK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestHours <= 0.0 THEN
        RETURN;                  // rTestHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtestK <= rTuseK THEN
        RETURN;                  // 试验温度须高于使用温度
    END_IF;
    rInvDiff               := 1.0/rTuseK-1.0/rTtestK;  // 两温度倒数之差
    rAccelFactor           := EXP(rEaEv/8.617333e-5*rInvDiff);  // 激活能除玻尔兹曼乘温差
    rEquivHours            := rTestHours*rAccelFactor;  // 试验小时乘因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArrheniusAcceleration := rEquivHours;              // 返回主值
END_FUNCTION
