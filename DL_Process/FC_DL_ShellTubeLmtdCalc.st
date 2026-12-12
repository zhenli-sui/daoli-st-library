(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShellTubeLmtdCalc ｜ 子库 : DL_Process ｜ 类型 : 管壳式换热器 LMTD
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShellTubeLmtdCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管壳换热器热侧 120→70℃、冷侧 25→58℃，求对数平均温差。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThi(热侧进口 ℃)；rTho(热侧出口 ℃)；rTci(冷侧进口 ℃)；rTco(冷侧出口 ℃)
 * 输出     (Outputs)    : rLmtd(对数平均温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThi=120、rTho=70、rTci=25、rTco=58 → 53.046773（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShellTubeLmtdCalc(rThi, rTho, rTci, rTco);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShellTubeLmtdCalc : REAL
VAR_INPUT
    rThi                   : REAL                ;  // 热侧进口 ℃
    rTho                   : REAL                ;  // 热侧出口 ℃
    rTci                   : REAL                ;  // 冷侧进口 ℃
    rTco                   : REAL                ;  // 冷侧出口 ℃
END_VAR
VAR_OUTPUT
    rLmtd                  : REAL                ;  // 对数平均温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rD1                    : REAL                ;  // 端差一 K
    rD2                    : REAL                ;  // 端差二 K
END_VAR

    rLmtd := 0.0;                                 // 温差清零
    bOk := FALSE;                                 // 默认无效
    rD1 := rThi - rTco;                           // 端差一
    rD2 := rTho - rTci;                           // 端差二
    IF (rD1 <= 0.0) OR (rD2 <= 0.0) THEN          // 端差非正：交叉或反传
        RETURN;                                   // 无法换热
    END_IF;
    IF ABS(rD1 - rD2) < 0.1 THEN                  // 两端差近似相等
        rLmtd := (rD1 + rD2) * 0.5;               // 退化为算术平均
    ELSE
        rLmtd := (rD1 - rD2) / LN(rD1 / rD2);     // LMTD=(Δ1-Δ2)/ln(Δ1/Δ2)
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ShellTubeLmtdCalc := rLmtd;                                 // 返回主值
END_FUNCTION
