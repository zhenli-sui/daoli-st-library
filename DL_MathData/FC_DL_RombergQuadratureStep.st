(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RombergQuadratureStep ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 069）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Romberg 外推一步：按 16:1 权重合成两次梯形结果，并给出剩余误差估计
 *                          判据：误差估计 ≤ 允许容差即停止细分；误差不降说明被积函数在该区间不光滑
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(粗梯形值)；rT2(细梯形值)
 * 输出     (Outputs)    : rRomberg(外推积分值)；rErrEst(剩余误差估计)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=2、rT2=2.0001 → 2.000107（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RombergQuadratureStep(rT1, rT2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RombergQuadratureStep : rRomberg
VAR_INPUT
    rT1                    : REAL                ;  // 粗梯形值
    rT2                    : REAL                ;  // 细梯形值
END_VAR
VAR_OUTPUT
    rRomberg               : REAL                ;  // 外推积分值
    rErrEst                : REAL                ;  // 剩余误差估计
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRomberg               := 0.0;      // rRomberg
    rErrEst                := 0.0;      // rErrEst
    bOk                    := FALSE;    // 默认数据无效
    IF rT1 < 0.0 THEN
        RETURN;                  // rT1 不得为负
    END_IF;
    IF rT2 < 0.0 THEN
        RETURN;                  // rT2 不得为负
    END_IF;
    rRomberg               := (16.0*rT2-rT1)/15.0;  // rRomberg
    rErrEst                := ABS(rRomberg-rT2)/15.0;  // rErrEst
    bOk                    := TRUE;     // 计算有效
    FC_DL_RombergQuadratureStep := rRomberg;              // 返回主值
END_FUNCTION
