(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimHeatExchangerNtu
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   换热器稳态仿真：ε-NTU 法求换热量与两侧出口温度，支持逆流与顺流。
 *   用 LMTD 法必须先猜出口温度再迭代，且冷热端温差接近时对数发散；ε-NTU 只需
 *   四个进口参数即可闭式求解，是仿真侧唯一稳妥的口径。
 *   逆流与顺流的 ε 公式不同，方向搞反在 NTU 大时会把有效度算成顺流上限
 *   Cr/(1+Cr)，逆流实际可达更高——本件用 bCounterFlow 显式选择，不做默认假设。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Incropera《Fundamentals of Heat and Mass Transfer》第 11 章
 *                         （ε-NTU 关系式与 Cr=1 极限）、VDI Heat Atlas 第 C 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 热容流率 C = ṁ·cp 单位 W/K；任一热容流率为 0 判无效，不返回除零值
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rMdHot/rCpHot   热侧质量流量 [kg/s] 与比热 [kJ/(kg·K)]
//   rThIn           热侧进口温度 [°C]
//   rMdCold/rCpCold 冷侧质量流量与比热（单位同上）
//   rTcIn           冷侧进口温度 [°C]
//   rUA             总传热系数×面积 [kW/K]
//   bCounterFlow    TRUE=逆流，FALSE=顺流
// 计算口径 / formula:
//   Ch = ṁh·cph，Cc = ṁc·cpc，Cmin=min，Cmax=max，Cr=Cmin/Cmax，NTU=UA/Cmin
//   逆流 ε=(1-e)/(1-Cr·e)，e=exp(-NTU(1-Cr))；Cr=1 时 ε=NTU/(1+NTU)
//   顺流 ε=(1-exp(-NTU(1+Cr)))/(1+Cr)；Cr=1 时 ε=(1-exp(-2NTU))/2
//   Q = ε·Cmin·(Th,in - Tc,in)；Th,out = Th,in - Q/Ch；Tc,out = Tc,in + Q/Cc
// 调用示例 / usage:
//   bOk := FC_DL_SimHeatExchangerNtu(rMdHot := 1.2, rCpHot := 4.18, rThIn := 90.0,
//           rMdCold := 2.0, rCpCold := 4.18, rTcIn := 20.0, rUA := 5.5,
//           bCounterFlow := TRUE, rQ => rQkw, rThOut => rTho, rTcOut => rTco,
//           rEps => rE, bValid => bV);
// 扫描周期 / 稳态量，工况变更时算（不必每拍）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimHeatExchangerNtu : BOOL
VAR_INPUT
    rMdHot      : REAL;
    rCpHot      : REAL;
    rThIn       : REAL;
    rMdCold     : REAL;
    rCpCold     : REAL;
    rTcIn       : REAL;
    rUA         : REAL;
    bCounterFlow: BOOL;
END_VAR
VAR_OUTPUT
    rQ      : REAL;   // 换热量 [kW]
    rThOut  : REAL;   // 热侧出口 [°C]
    rTcOut  : REAL;   // 冷侧出口 [°C]
    rEps    : REAL;   // 有效度 [-]
    rNtu    : REAL;   // 传热单元数 [-]
    rCr     : REAL;   // 热容比 [-]
    bValid  : BOOL;
END_VAR
VAR
    rCh   : REAL;
    rCc   : REAL;
    rCmin : REAL;
    rCmax : REAL;
    rE    : REAL;
    rTmp  : REAL;
END_VAR

// 段 1｜入参校验：热容流率必须为正，否则一切无量纲量无意义
bValid := FALSE;
rQ := 0.0;
rThOut := rThIn;
rTcOut := rTcIn;
rEps := 0.0;
rNtu := 0.0;
rCr := 0.0;

IF (rMdHot > 0.0) AND (rCpHot > 0.0) AND (rMdCold > 0.0) AND (rCpCold > 0.0) AND (rUA > 0.0) THEN
    rCh := rMdHot * rCpHot;
    rCc := rMdCold * rCpCold;

    IF rCh < rCc THEN
        rCmin := rCh;
        rCmax := rCc;
    ELSE
        rCmin := rCc;
        rCmax := rCh;
    END_IF;

    rCr := rCmin / rCmax;
    rNtu := rUA / rCmin;

    // 段 2｜ε 计算，Cr≈1 时单独取极限（通用式在该点 0/0）
    IF rCr > 0.9999 THEN
        IF bCounterFlow THEN
            rE := rNtu / (1.0 + rNtu);
        ELSE
            rE := (1.0 - EXP(0.0 - 2.0 * rNtu)) / 2.0;
        END_IF;
    ELSE
        IF bCounterFlow THEN
            rTmp := EXP(0.0 - rNtu * (1.0 - rCr));
            rE := (1.0 - rTmp) / (1.0 - rCr * rTmp);
        ELSE
            rE := (1.0 - EXP(0.0 - rNtu * (1.0 + rCr))) / (1.0 + rCr);
        END_IF;
    END_IF;

    // 段 3｜有效度上界夹紧（数值极限保护，不改变物理结论）
    IF rE > 1.0 THEN
        rE := 1.0;
    END_IF;
    IF rE < 0.0 THEN
        rE := 0.0;
    END_IF;

    rEps := rE;
    rQ := rE * rCmin * (rThIn - rTcIn);
    rThOut := rThIn - rQ / rCh;
    rTcOut := rTcIn + rQ / rCc;
    bValid := TRUE;
END_IF;

FC_DL_SimHeatExchangerNtu := bValid;
END_FUNCTION
