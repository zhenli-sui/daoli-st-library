(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineRoundnessDeviationCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         圆度（一阶谐波去偏心）与偏心量。圆度不等于「最大半径减最小半径」：
 *                         一个完美的圆装偏 5 µm，原始极差就是 10 µm，直接被判超差，而实际
 *                         形状是好的。必须先把安装偏心（回转中心与测量中心不重合产生的一阶
 *                         谐波 r(θ)=e·cos(θ−φ)）扣掉，剩下的才是形状误差。
 *                         本件用 8 点均布采样拟合一阶谐波（a、b 两个分量），再以「去谐波后
 *                         半径的峰谷差」作为圆度，偏心幅度 e=√(a²+b²) 单列输出。
 *                         这样现场能一眼分开两类问题：偏心大而圆度小 = 装夹/对中问题；
 *                         偏心小而圆度大 = 主轴回转误差或进给干涉（形状问题）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         GB/T 6403.4 圆度与圆柱度公差、GB/T 17421.1 机床检验通则
 *                         （主轴回转误差与工件圆度检验）、ISO 12181 圆度定义；
 *                         8 点均布一阶谐波最小二乘拟合（a=2/n·Σr·cosθ、b=2/n·Σr·sinθ）
 *                         为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         SIN/COS/SQRT 标准函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 半径 µm，角度按采样序号均布（首点 0°），公差 µm。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aRadUm     : ARRAY[1..8] OF REAL ｜ 8 点均布半径 µm（首点对应 0°）
// [IN   ] nCount     : INT  ｜ 实际有效点数 1~8（越界自动夹紧，定长数组零变长透传）
// [IN   ] rTolUm     : REAL ｜ 圆度公差 µm
// [OUT  ] rMeanUm    : REAL ｜ 平均半径 µm（参考圆）
// [OUT  ] rRoundUm   : REAL ｜ 去一阶谐波圆度 µm（判定用）
// [OUT  ] rRawSpanUm : REAL ｜ 原始极差 µm（含偏心，仅供对账）
// [OUT  ] rEccUm     : REAL ｜ 偏心幅度 µm（一阶谐波幅值）
// [OUT  ] nLevel     : INT  ｜ 0 合格 1 接近（>80% 公差）2 超差
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   平均半径 r̄ = Σr/n
//   一阶谐波分量 a = (2/n)·Σ r·cosθᵢ，b = (2/n)·Σ r·sinθᵢ，θᵢ=(i−1)·360/n
//   偏心幅度 e = √(a² + b²)
//   去谐波半径 r'ᵢ = rᵢ − a·cosθᵢ − b·sinθᵢ
//   圆度 = max(r') − min(r')；原始极差 = max(r) − min(r)
//   判级：圆度 > 公差 → 2；> 0.8×公差 → 1
// 调用示例 / usage:
//   aR[1] := 500.2; aR[2] := 500.6; ... aR[8] := 499.8;   // 8 点均布
//   rRd := FC_DL_MachineRoundnessDeviationCalc(aRadUm := aR, nCount := 8, rTolUm := 5.0,
//           rMeanUm => rM, rRoundUm => rRd, rRawSpanUm => rSp, rEccUm => rEc,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每件测量后），不参与周期扫描
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineRoundnessDeviationCalc : REAL
VAR_INPUT
    aRadUm : ARRAY[1..8] OF REAL;   // 8 点半径 [um] / Radius samples
    nCount : INT;                   // 有效点数 [-] / Valid count
    rTolUm : REAL;                  // 圆度公差 [um] / Roundness tolerance
END_VAR
VAR_OUTPUT
    rMeanUm    : REAL;   // 平均半径 [um] / Mean radius
    rRoundUm   : REAL;   // 去偏心圆度 [um] / Roundness
    rRawSpanUm : REAL;   // 原始极差 [um] / Raw span
    rEccUm     : REAL;   // 偏心幅度 [um] / Eccentricity
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;      // 非有限闸 [-] / Finiteness gate
    DL_NEAR : REAL := 0.8;         // 接近带 [-] / Near band
    DL_PI   : REAL := 3.14159265;  // 圆周率 [-] / Pi
    DL_DEG  : REAL := 45.0;        // 8 点均布角步长 [deg] / angular step
    DL_TWO  : REAL := 2.0;         // 谐波系数分子 [-] / harmonic factor
END_VAR
VAR
    i        : INT;     // 循环下标 [-] / Loop index
    nUse     : INT;     // 夹紧后的点数 [-] / Clamped count
    nDiv     : INT;     // 角度除数（点数）[-] / angle divisor
    rSum     : REAL;    // 半径和 [um] / Radius sum
    rMax     : REAL;    // 最大半径 [um] / Max radius
    rMin     : REAL;    // 最小半径 [um] / Min radius
    rA       : REAL;    // 一阶余弦分量 [um] / first harmonic cosine
    rB       : REAL;    // 一阶正弦分量 [um] / first harmonic sine
    rAng     : REAL;    // 当前角 [rad] / current angle
    rCos     : REAL;    // cos 中间量 [-] / cos
    rSin     : REAL;    // sin 中间量 [-] / sin
    rRes     : REAL;    // 去谐波半径 [um] / residual radius
    rHiRes   : REAL;    // 去谐波最大 [um] / max residual
    rLoRes   : REAL;    // 去谐波最小 [um] / min residual
END_VAR

// 段 1｜预置
FC_DL_MachineRoundnessDeviationCalc := -1.0;
rMeanUm := 0.0;
rRoundUm := 0.0;
rRawSpanUm := 0.0;
rEccUm := 0.0;
nLevel := 0;
bBad := FALSE;
rSum := 0.0;
rMax := -DL_BIG;
rMin := DL_BIG;
rA := 0.0;
rB := 0.0;
rHiRes := -DL_BIG;
rLoRes := DL_BIG;

// 段 2｜域闸：点数夹紧到 1..8（定长数组，禁止越界）
IF (nCount < 1) OR (rTolUm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
nUse := nCount;
IF nUse > 8 THEN
    nUse := 8;
END_IF;
nDiv := nUse;

// 段 3｜采样有效性（非有限值属测量失败；半径非正属装夹错）
FOR i := 1 TO 8 DO
    IF NOT (aRadUm[i] > -DL_BIG AND aRadUm[i] < DL_BIG) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_FOR;
FOR i := 1 TO nUse DO
    IF aRadUm[i] <= 0.0 THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_FOR;

// 段 4｜均值、极值、一阶谐波分量（均布采样下 Σcos=Σsin=0，故与均值无关）
FOR i := 1 TO nUse DO
    rSum := rSum + aRadUm[i];
    IF aRadUm[i] > rMax THEN
        rMax := aRadUm[i];
    END_IF;
    IF aRadUm[i] < rMin THEN
        rMin := aRadUm[i];
    END_IF;
    rAng := INT_TO_REAL(i - 1) * (DL_TWO * DL_PI / INT_TO_REAL(nDiv));
    rCos := COS(rAng);
    rSin := SIN(rAng);
    rA := rA + aRadUm[i] * rCos;
    rB := rB + aRadUm[i] * rSin;
END_FOR;
rMeanUm := rSum / INT_TO_REAL(nUse);
rA := DL_TWO * rA / INT_TO_REAL(nUse);   // a = 2/n · Σ r cosθ
rB := DL_TWO * rB / INT_TO_REAL(nUse);   // b = 2/n · Σ r sinθ
rEccUm := SQRT(rA * rA + rB * rB);
rRawSpanUm := rMax - rMin;

// 段 5｜去一阶谐波后再取峰谷差（这才是形状误差）
FOR i := 1 TO nUse DO
    rAng := INT_TO_REAL(i - 1) * (DL_TWO * DL_PI / INT_TO_REAL(nDiv));
    rRes := aRadUm[i] - rA * COS(rAng) - rB * SIN(rAng);
    IF rRes > rHiRes THEN
        rHiRes := rRes;
    END_IF;
    IF rRes < rLoRes THEN
        rLoRes := rRes;
    END_IF;
END_FOR;
rRoundUm := rHiRes - rLoRes;

// 段 6｜判级
IF rRoundUm > rTolUm THEN
    nLevel := 2;
ELSIF rRoundUm > DL_NEAR * rTolUm THEN
    nLevel := 1;
END_IF;

FC_DL_MachineRoundnessDeviationCalc := rRoundUm;
END_FUNCTION
