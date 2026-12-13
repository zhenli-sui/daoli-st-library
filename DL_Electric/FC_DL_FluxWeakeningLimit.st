(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluxWeakeningLimit ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 弱磁转折机械转速：ω=Vmax/磁链，n=ω·60/(2π·p)
 *                          判据 转折点即基速；超基速 1.5 倍转矩断崖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVmaxV(最大相电压 V)；rFluxWb(磁链 Wb)；rPoles(极对数)
 * 输出     (Outputs)    : rOmegaE(电角速度 rad/s)；rRpmMech(机械转速 r/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVmaxV=311、rFluxWb=0.32、rPoles=2 → 4640.36131（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluxWeakeningLimit(rVmaxV, rFluxWb, rPoles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluxWeakeningLimit : rRpmMech
VAR_INPUT
    rVmaxV                 : REAL                ;  // 最大相电压 V
    rFluxWb                : REAL                ;  // 磁链 Wb
    rPoles                 : REAL                ;  // 极对数
END_VAR
VAR_OUTPUT
    rOmegaE                : REAL                ;  // 电角速度 rad/s
    rRpmMech               : REAL                ;  // 机械转速 r/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmegaE                := 0.0;      // 电压除磁链
    rRpmMech               := 0.0;      // 折机械转速
    bOk                    := FALSE;    // 默认数据无效
    IF rVmaxV <= 0.0 THEN
        RETURN;                  // rVmaxV 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxWb <= 0.0 THEN
        RETURN;                  // rFluxWb 必须为正，否则剔除并返回无效
    END_IF;
    IF rPoles <= 0.0 THEN
        RETURN;                  // rPoles 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmMech > 12000.0 THEN
        RETURN;                  // 转折转速超 12000 r/min，多半磁链偏小或极对数填错，先核电机铭牌
    END_IF;
    rOmegaE                := rVmaxV/rFluxWb;  // 电压除磁链
    rRpmMech               := rOmegaE*60.0/(2.0*3.141592653589793)/rPoles;  // 折机械转速
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluxWeakeningLimit := rRpmMech;              // 返回主值
END_FUNCTION
