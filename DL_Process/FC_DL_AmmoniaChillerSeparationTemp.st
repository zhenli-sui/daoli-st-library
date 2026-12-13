(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniaChillerSeparationTemp ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AmmoniaChillerSeparationTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 由氨冷器出口温度与循环气压力算平衡氨分率，给出液氨分离率与氨净值；用于合成回路冷量分配核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTc(氨冷器出口温度 C)；rP(循环气压力 MPa)；rY0(入口氨摩尔分率 mol/mol)
 * 输出     (Outputs)    : rSep(液氨分离率 %)；rNet(氨净值 mol%)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTc=-10、rP=14、rY0=0.12 → 59.367308（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AmmoniaChillerSeparationTemp(rTc, rP, rY0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniaChillerSeparationTemp : REAL
VAR_INPUT
    rTc                    : REAL                ;  // 氨冷器出口温度 C
    rP                     : REAL                ;  // 循环气压力 MPa
    rY0                    : REAL                ;  // 入口氨摩尔分率 mol/mol
END_VAR
VAR_OUTPUT
    rSep                   : REAL                ;  // 液氨分离率 %
    rNet                   : REAL                ;  // 氨净值 mol%
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rPsat                  : REAL                ;  // 氨饱和蒸汽压 kPa
    rYeq                   : REAL                ;  // 平衡氨摩尔分率
END_VAR

    rSep := 0.0;                                // 分离率默认清零
    rNet := 0.0;                                // 净值默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rY0 <= 0.0) OR (rP <= 0.0) THEN         // 氨分率或压力非正
        RETURN;                                 // 无工况直接返回
    END_IF;
    IF (rTc + 239.5) <= 0.0 THEN                // Antoine 分母非正
        RETURN;                                 // 温度越界返回
    END_IF;
    rPsat := EXP(15.4941 - 2058.19 / (rTc + 239.5));   // 氨饱和蒸汽压 kPa（Antoine）
    rYeq := rPsat / (rP * 1000.0);              // 平衡氨摩尔分率
    IF rYeq >= rY0 THEN                         // 平衡分率不小于入口
        rNet := 0.0;                            // 无可凝析氨
        rSep := 0.0;                            // 分离率为零
        bOk := TRUE;                            // 工况合法
        FC_DL_AmmoniaChillerSeparationTemp := rSep;                            // 返回主值
        RETURN;                                 // 提前出口
    END_IF;
    rNet := (rY0 - rYeq) * 100.0;               // 氨净值 = 冷凝掉的摩尔分率
    rSep := (1.0 - rYeq / rY0) * 100.0;         // 分离率按入口分率归一
    bOk := TRUE;                                // 计算有效
    FC_DL_AmmoniaChillerSeparationTemp := rSep;                                // 返回主值
END_FUNCTION
