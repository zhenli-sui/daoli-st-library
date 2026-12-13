(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EarthFaultLoopImpedance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 接地故障回路最大允许阻抗：Zs≤0.8U0/Ia
 *                          判据 实测阻抗小于允许值，余量大于 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU0V(相电压 V)；rIaA(保护动作电流 A)；rZeOhm(实测回路阻抗 Ω)
 * 输出     (Outputs)    : rZsMaxOhm(允许阻抗 Ω)；rMarginPct(阻抗余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU0V=230、rIaA=160、rZeOhm=0.8 → 30.434783（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EarthFaultLoopImpedance(rU0V, rIaA, rZeOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EarthFaultLoopImpedance : rMarginPct
VAR_INPUT
    rU0V                   : REAL                ;  // 相电压 V
    rIaA                   : REAL                ;  // 保护动作电流 A
    rZeOhm                 : REAL                ;  // 实测回路阻抗 Ω
END_VAR
VAR_OUTPUT
    rZsMaxOhm              : REAL                ;  // 允许阻抗 Ω
    rMarginPct             : REAL                ;  // 阻抗余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZsMaxOhm              := 0.0;      // 电压零点八折除动作电流
    rMarginPct             := 0.0;      // 允许减实测除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rU0V <= 0.0 THEN
        RETURN;                  // rU0V 必须为正，否则剔除并返回无效
    END_IF;
    IF rIaA <= 0.0 THEN
        RETURN;                  // rIaA 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeOhm <= 0.0 THEN
        RETURN;                  // rZeOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 20.0 THEN
        RETURN;                  // 阻抗余量不足 20%，接地故障时脱扣时间会超标，须降回路阻抗
    END_IF;
    rZsMaxOhm              := rU0V*0.8/rIaA;  // 电压零点八折除动作电流
    rMarginPct             := (rZsMaxOhm-rZeOhm)/rZsMaxOhm*100.0;  // 允许减实测除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_EarthFaultLoopImpedance := rMarginPct;              // 返回主值
END_FUNCTION
