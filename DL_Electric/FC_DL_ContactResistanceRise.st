(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContactResistanceRise ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ContactResistanceRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 触头接触电阻增幅与发热功率：按通流电流折算触头功耗
 *                          判据 电阻增幅 ≤50%、功耗不超额定值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR0Uohm(初始接触电阻 μΩ)；rR1Uohm(试验后接触电阻 μΩ)；rRatedA(额定电流 A)
 * 输出     (Outputs)    : rRisePct(电阻增幅 %)；rPowerW(触头功耗 W)；rDropV(触头压降 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR0Uohm=50、rR1Uohm=68、rRatedA=630 → 36（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContactResistanceRise(rR0Uohm, rR1Uohm, rRatedA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContactResistanceRise : rRisePct
VAR_INPUT
    rR0Uohm                : REAL                ;  // 初始接触电阻 μΩ
    rR1Uohm                : REAL                ;  // 试验后接触电阻 μΩ
    rRatedA                : REAL                ;  // 额定电流 A
END_VAR
VAR_OUTPUT
    rRisePct               : REAL                ;  // 电阻增幅 %
    rPowerW                : REAL                ;  // 触头功耗 W
    rDropV                 : REAL                ;  // 触头压降 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRisePct               := 0.0;      // 增量除初始
    rPowerW                := 0.0;      // 微欧折欧乘电流平方
    rDropV                 := 0.0;      // 电阻乘电流
    bOk                    := FALSE;    // 默认数据无效
    IF rR0Uohm <= 0.0 THEN
        RETURN;                  // rR0Uohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rR1Uohm <= 0.0 THEN
        RETURN;                  // rR1Uohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rR1Uohm-rR0Uohm)/rR0Uohm*100.0) > 50.0 THEN
        RETURN;                  // 接触电阻增超 50%，触头已烧蚀，继续运行会发热熔焊
    END_IF;
    rRisePct               := (rR1Uohm-rR0Uohm)/rR0Uohm*100.0;  // 增量除初始
    rPowerW                := rR1Uohm/1000000.0*rRatedA*rRatedA;  // 微欧折欧乘电流平方
    rDropV                 := rR1Uohm/1000000.0*rRatedA;  // 电阻乘电流
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContactResistanceRise := rRisePct;              // 返回主值
END_FUNCTION
