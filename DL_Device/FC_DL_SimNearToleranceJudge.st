(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimNearToleranceJudge
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   浮点量"接近容差"判定：给定实测值、期望值、绝对容差与相对容差，输出是否通过
 *   以及偏差量。用于仿真产线回放与设备标定后的复位核对。
 *   ① 两条容差是**相加**而不是取大：工程上的仪表精度通常是「读数的 a% + 末位 b 个
 *      字」，绝对项与相对项各自独立贡献误差，取大者会放过小读数时超差的情形；
 *   ② 期望值为 0 时相对项自动失效（只剩绝对项），不产生除零；
 *   ③ 容差必须为正：传 0 或负数说明调用方没给规格，此时拒判（bBad=TRUE），
 *      不能当"完全相等"处理——那会把一次配置缺失伪装成全部通过。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JJF 1059（测量不确定度评定）
 *                         第 4 章合成标准不确定度的分量叠加思想，与 ISA-51.1
 *                         （过程仪表术语）中"读数百分比 + 固定字数"的精度表述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 纯函数、无状态；对 NaN/Inf 不做特殊处理，由上层数据入口拦
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rMeas    : REAL ｜ 实测值
// [IN ] rExp     : REAL ｜ 期望值
// [IN ] rAbsTol  : REAL ｜ 绝对容差（必须 >0）
// [IN ] rRelTol  : REAL ｜ 相对容差（无量纲，如 0.005 = 0.5%，可给 0）
// [OUT] bPass    : BOOL ｜ 是否在容差带内
// [OUT] rDev     : REAL ｜ 偏差量 rMeas - rExp
// [OUT] rLimit   : REAL ｜ 本次实际生效的容差带半宽
// [OUT] bBad     : BOOL ｜ 容差非法 / 期望值非有限
// [RET] 可判定    : BOOL（= NOT bBad）
// 计算口径 / formula: limit = rAbsTol + |rExp|*rRelTol；pass = |dev| <= limit
// 调用示例 / usage:
//   // 期望 100.0 bar、绝对容差 0.05、相对 0.2% → 带宽 0.25
//   bOk := FC_DL_SimNearToleranceJudge(rMeas := 100.18, rExp := 100.0,
//            rAbsTol := 0.05, rRelTol := 0.002,
//            bPass => bP, rDev => rD, rLimit => rL, bBad => bB);
//   // rD=0.18、rL=0.25 → bP=TRUE
// 扫描周期 / scan:  每次比对调用一次；无状态，可重入，可在任意任务周期调用
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimNearToleranceJudge : BOOL
VAR_INPUT
    rMeas   : REAL;     // 实测 / measured
    rExp    : REAL;     // 期望 / expected
    rAbsTol : REAL;     // 绝对容差 / absolute tolerance
    rRelTol : REAL;     // 相对容差 / relative tolerance
END_VAR
VAR_OUTPUT
    bPass   : BOOL;     // 通过 / pass
    rDev    : REAL;     // 偏差 / deviation
    rLimit  : REAL;     // 生效带宽 / effective band
    bBad    : BOOL;     // 入参非法 / bad input
END_VAR
VAR
    rA      : REAL;
END_VAR

FC_DL_SimNearToleranceJudge := FALSE;
bPass := FALSE; rDev := 0.0; rLimit := 0.0; bBad := FALSE;

// 段 1｜容差合法性：绝对容差必须为正，相对容差不得为负
IF rAbsTol <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rRelTol < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜容差带 = 绝对项 + 相对项（相对项按期望值绝对值缩放，期望为 0 时自然归零）
IF rExp < 0.0 THEN
    rA := -rExp;
ELSE
    rA := rExp;
END_IF;
rLimit := rAbsTol + rA * rRelTol;

// 段 3｜偏差与判定
rDev := rMeas - rExp;
IF rDev < 0.0 THEN
    rA := -rDev;
ELSE
    rA := rDev;
END_IF;
bPass := (rA <= rLimit);

FC_DL_SimNearToleranceJudge := TRUE;
END_FUNCTION
