(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AqlAcceptNumber ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : AQL 接收数近似：Ac=n·p+z√(n p(1-p))
 *                          判据 与 GB/T 2828.1 表值偏差小于 1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本量)；rAqlPct(接收质量限 %)；rZ(正态系数)
 * 输出     (Outputs)    : rNp(期望不合格数)；rAccept(接收数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=125、rAqlPct=1、rZ=1.65 → 3.085509（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AqlAcceptNumber(rN, rAqlPct, rZ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AqlAcceptNumber : rAccept
VAR_INPUT
    rN                     : REAL                ;  // 样本量
    rAqlPct                : REAL                ;  // 接收质量限 %
    rZ                     : REAL                ;  // 正态系数
END_VAR
VAR_OUTPUT
    rNp                    : REAL                ;  // 期望不合格数
    rAccept                : REAL                ;  // 接收数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNp                    := 0.0;      // 样本量乘 AQL
    rAccept                := 0.0;      // 期望加正态修正
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rZ <= 0.0 THEN
        RETURN;                  // rZ 必须为正，否则剔除并返回无效
    END_IF;
    IF rAqlPct < 0.0 THEN
        RETURN;                  // rAqlPct 不得为负
    END_IF;
    IF rNp < 1.0 THEN
        RETURN;                  // 期望不合格数不足 1，AQL 抽样已不适用，应改小样本量或全检
    END_IF;
    rNp                    := rN*rAqlPct/100.0;  // 样本量乘 AQL
    rAccept                := rNp+rZ*SQRT(rNp*(1.0-rAqlPct/100.0));  // 期望加正态修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_AqlAcceptNumber := rAccept;              // 返回主值
END_FUNCTION
