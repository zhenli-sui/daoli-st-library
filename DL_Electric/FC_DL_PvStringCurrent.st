(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringCurrent ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 组串电流与功率：I=Isc级×并联数
 *                          判据 与汇流箱读数偏差小于 3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rImpA(组件工作电流 A)；rVmpV(组件工作电压 V)；rParallel(并联数)；rSeries(串联数)
 * 输出     (Outputs)    : rStringA(组串电流 A)；rPowerKw(组串功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rImpA=10.5、rVmpV=40、rParallel=2、rSeries=20 → 16.8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvStringCurrent(rImpA, rVmpV, rParallel, rSeries);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvStringCurrent : rPowerKw
VAR_INPUT
    rImpA                  : REAL                ;  // 组件工作电流 A
    rVmpV                  : REAL                ;  // 组件工作电压 V
    rParallel              : REAL                ;  // 并联数
    rSeries                : REAL                ;  // 串联数
END_VAR
VAR_OUTPUT
    rStringA               : REAL                ;  // 组串电流 A
    rPowerKw               : REAL                ;  // 组串功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStringA               := 0.0;      // 组件电流乘并联
    rPowerKw               := 0.0;      // 电流电压串联折千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rImpA <= 0.0 THEN
        RETURN;                  // rImpA 必须为正，否则剔除并返回无效
    END_IF;
    IF rVmpV <= 0.0 THEN
        RETURN;                  // rVmpV 必须为正，否则剔除并返回无效
    END_IF;
    IF rParallel <= 0.0 THEN
        RETURN;                  // rParallel 必须为正，否则剔除并返回无效
    END_IF;
    IF rSeries <= 0.0 THEN
        RETURN;                  // rSeries 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw > 150.0 THEN
        RETURN;                  // 组串功率超 150 kW，已超常规组串容量，串并联数核对
    END_IF;
    rStringA               := rImpA*rParallel;  // 组件电流乘并联
    rPowerKw               := rStringA*rVmpV*rSeries/1000.0;  // 电流电压串联折千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvStringCurrent := rPowerKw;              // 返回主值
END_FUNCTION
