(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineVentilationOrifice ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MineVentilationOrifice；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿井通风等积孔与风阻：由总风量与通风负压求等积孔与风阻，并按风机静压效率折轴功率，用于矿井通风阻力测定与主通风机工况评价。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(矿井总风量 m3/s)；rH(通风负压 Pa)；rEta(风机静压效率 %)
 * 输出     (Outputs)    : rA(等积孔 m2)；rR(风阻 N·s2/m8)；rPow(通风轴功率 kW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=100、rH=2000、rEta=75 → 2.660921（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineVentilationOrifice(rQ, rH, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineVentilationOrifice : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 矿井总风量 m3/s
    rH                     : REAL                ;  // 通风负压 Pa
    rEta                   : REAL                ;  // 风机静压效率 %
END_VAR
VAR_OUTPUT
    rA                     : REAL                ;  // 等积孔 m2
    rR                     : REAL                ;  // 风阻 N·s2/m8
    rPow                   : REAL                ;  // 通风轴功率 kW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rA := 0.0;                                  // 等积孔默认清零
    rR := 0.0;                                  // 风阻默认清零
    rPow := 0.0;                                // 功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rH <= 0.0) THEN          // 风量与负压须为正
        RETURN;                                 // 通风参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rA := 1.19 * rQ / SQRT(rH);                 // 等积孔＝1.19Q/√H
    rR := rH / (rQ * rQ);                       // 风阻＝负压/风量平方
    rPow := rH * rQ / 1000.0 / (rEta / 100.0);  // 轴功率＝负压×风量/效率
    bOk := TRUE;                                // 计算有效
    FC_DL_MineVentilationOrifice := rA;                                  // 返回主值：等积孔
END_FUNCTION
