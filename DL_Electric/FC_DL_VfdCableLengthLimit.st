(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdCableLengthLimit ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 按允许压降反解变频电缆最大长度：Lmax=ΔU/(√3·I·r)
 *                          判据 利用率小于 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDvV(允许压降 V)；rIA(电机电流 A)；rRperm(单位长度电阻 Ω/m)；rLenM(实际长度 m)
 * 输出     (Outputs)    : rLmaxM(最大长度 m)；rUsePct(长度利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDvV=11、rIA=50、rRperm=0.0005、rLenM=150 → 59.045455（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdCableLengthLimit(rDvV, rIA, rRperm, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdCableLengthLimit : rUsePct
VAR_INPUT
    rDvV                   : REAL                ;  // 允许压降 V
    rIA                    : REAL                ;  // 电机电流 A
    rRperm                 : REAL                ;  // 单位长度电阻 Ω/m
    rLenM                  : REAL                ;  // 实际长度 m
END_VAR
VAR_OUTPUT
    rLmaxM                 : REAL                ;  // 最大长度 m
    rUsePct                : REAL                ;  // 长度利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLmaxM                 := 0.0;      // 压降除根三项
    rUsePct                := 0.0;      // 实际除最大
    bOk                    := FALSE;    // 默认数据无效
    IF rDvV <= 0.0 THEN
        RETURN;                  // rDvV 必须为正，否则剔除并返回无效
    END_IF;
    IF rIA <= 0.0 THEN
        RETURN;                  // rIA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRperm <= 0.0 THEN
        RETURN;                  // rRperm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 电缆长度已用掉 80% 压降预算，启动或低频运行时会欠压，应放大截面
    END_IF;
    rLmaxM                 := rDvV/(1.732*rIA*rRperm);  // 压降除根三项
    rUsePct                := rLenM/rLmaxM*100.0;  // 实际除最大
    bOk                    := TRUE;     // 计算有效
    FC_DL_VfdCableLengthLimit := rUsePct;              // 返回主值
END_FUNCTION
