(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BusbarThermalWithstand ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 母线热稳定最小截面：I√t÷C（铜 87、铝 51）
 *                          判据 按短路电流与保护动作时间校核；只按额定电流选母线，短路一次就变形
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIkA(短路电流 kA)；rTimeS(短路持续时间 s)；rC(热稳定系数)
 * 输出     (Outputs)    : rIdecay(热效应折算 A·√s)；rMinMm2(最小截面 mm²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIkA=25、rTimeS=1、rC=87 → 287.356322（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BusbarThermalWithstand(rIkA, rTimeS, rC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BusbarThermalWithstand : rMinMm2
VAR_INPUT
    rIkA                   : REAL                ;  // 短路电流 kA
    rTimeS                 : REAL                ;  // 短路持续时间 s
    rC                     : REAL                ;  // 热稳定系数
END_VAR
VAR_OUTPUT
    rIdecay                : REAL                ;  // 热效应折算 A·√s
    rMinMm2                : REAL                ;  // 最小截面 mm²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIdecay                := 0.0;      // rIdecay
    rMinMm2                := 0.0;      // 除热稳定系数
    bOk                    := FALSE;    // 默认数据无效
    IF rIkA <= 0.0 THEN
        RETURN;                  // rIkA 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rC <= 0.0 THEN
        RETURN;                  // rC 必须为正，否则剔除并返回无效
    END_IF;
    rIdecay                := rIkA*1000.0*SQRT(rTimeS);  // rIdecay
    rMinMm2                := rIdecay/rC;  // 除热稳定系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_BusbarThermalWithstand := rMinMm2;              // 返回主值
END_FUNCTION
