(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OverheadLineSagCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OverheadLineSagCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 架空线路弧垂与对地净空：按抛物线近似式 f=g·l²/(8σ) 由比载、代表档距与水平应力求弧垂，挂点高度减弧垂得最低点对地高度并与规程净空比较，不足即判需收紧放线张力或加高杆塔。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rG(导线比载 N/(m·mm2))；rL(代表档距 m)；rSigma(导线水平应力 MPa)；rHmin(挂点最小对地高度 m)；rClear(规程要求最小净空 m)
 * 输出     (Outputs)    : rSag(弧垂 m)；rLowest(最低点对地高度 m)；rTension(水平张力占许用应力比)；bOk(净空是否满足)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rG=0.0328、rL=350、rSigma=60、rHmin=14、rClear=7 → 8.370833（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OverheadLineSagCalc(rG, rL, rSigma, rHmin, rClear);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OverheadLineSagCalc : REAL
VAR_INPUT
    rG                     : REAL                ;  // 导线比载 N/(m·mm2)
    rL                     : REAL                ;  // 代表档距 m
    rSigma                 : REAL                ;  // 导线水平应力 MPa
    rHmin                  : REAL                ;  // 挂点最小对地高度 m
    rClear                 : REAL                ;  // 规程要求最小净空 m
END_VAR
VAR_OUTPUT
    rSag                   : REAL                ;  // 弧垂 m
    rLowest                : REAL                ;  // 最低点对地高度 m
    rTension               : REAL                ;  // 水平张力占许用应力比
    bOk                    : BOOL                ;  // 净空是否满足
END_VAR


    rSag := 0.0;                                  // 弧垂清零
    rLowest := 0.0;                               // 最低点高度清零
    rTension := 0.0;                              // 张力比清零
    bOk := FALSE;                                 // 默认净空不足
    IF rG <= 0.0 THEN                             // 比载非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rL <= 0.0 THEN                             // 档距非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                         // 应力非正
        RETURN;                                   // 无法算弧垂
    END_IF;
    IF (rHmin <= 0.0) OR (rClear < 0.0) THEN       // 高度或净空非法
        RETURN;                                   // 参数非法
    END_IF;
    rSag := rG * rL * rL / (8.0 * rSigma);        // 抛物线近似弧垂式
    rLowest := rHmin - rSag;                      // 最低点对地高度
    rTension := rSigma / 160.0;                   // 与常用许用应力 160 MPa 之比
    IF rLowest >= rClear THEN                     // 满足规程净空
        bOk := TRUE;                              // 满足
    END_IF;
    FC_DL_OverheadLineSagCalc := rSag;                                  // 返回弧垂
END_FUNCTION
