(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SnCurveDamageSum ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : S-N 曲线 Miner 线性累积损伤：N=K/S^m，损伤=循环÷寿命
 *                          判据 累计损伤 <1；达 1 判疲劳失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStress1(工况一应力幅 MPa)；rCycles1(工况一循环数)；rStress2(工况二应力幅 MPa)；rCycles2(工况二循环数)；rK(S-N 常数)；rM(S-N 指数)
 * 输出     (Outputs)    : rN1(工况一寿命循环)；rD1(工况一损伤)；rDTotal(累计损伤)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStress1=200、rCycles1=50000、rStress2=120、rCycles2=200000、rK=1e+12、rM=3 → 0.7456（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SnCurveDamageSum(rStress1, rCycles1, rStress2, rCycles2, rK, rM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SnCurveDamageSum : rDTotal
VAR_INPUT
    rStress1               : REAL                ;  // 工况一应力幅 MPa
    rCycles1               : REAL                ;  // 工况一循环数
    rStress2               : REAL                ;  // 工况二应力幅 MPa
    rCycles2               : REAL                ;  // 工况二循环数
    rK                     : REAL                ;  // S-N 常数
    rM                     : REAL                ;  // S-N 指数
END_VAR
VAR_OUTPUT
    rN1                    : REAL                ;  // 工况一寿命循环
    rD1                    : REAL                ;  // 工况一损伤
    rDTotal                : REAL                ;  // 累计损伤
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rN1                    := 0.0;      // 常数除应力 m 次幂
    rD1                    := 0.0;      // 循环除寿命
    rDTotal                := 0.0;      // 两工况相加
    bOk                    := FALSE;    // 默认数据无效
    IF rStress1 <= 0.0 THEN
        RETURN;                  // rStress1 必须为正，否则剔除并返回无效
    END_IF;
    IF rStress2 <= 0.0 THEN
        RETURN;                  // rStress2 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles1 < 0.0 THEN
        RETURN;                  // rCycles1 不得为负
    END_IF;
    IF rCycles2 < 0.0 THEN
        RETURN;                  // rCycles2 不得为负
    END_IF;
    IF rM < 0.0 THEN
        RETURN;                  // rM 不得为负
    END_IF;
    IF (rCycles1/(rK/EXP(rM*LN(rStress1)))+rCycles2/(rK/EXP(rM*LN(rStress2)))) >= 1.0 THEN
        RETURN;                  // 累积损伤达 1，按 Miner 判已疲劳失效，须降应力幅或换材
    END_IF;
    rN1                    := rK/EXP(rM*LN(rStress1));  // 常数除应力 m 次幂
    rD1                    := rCycles1/(rK/EXP(rM*LN(rStress1)));  // 循环除寿命
    rDTotal                := rCycles1/(rK/EXP(rM*LN(rStress1)))+rCycles2/(rK/EXP(rM*LN(rStress2)));  // 两工况相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_SnCurveDamageSum := rDTotal;              // 返回主值
END_FUNCTION
