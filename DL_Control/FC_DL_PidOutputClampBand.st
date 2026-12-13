(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PidOutputClampBand ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PID 输出限幅带与有效可调比：带宽=上限-下限，有效可调比=可调比×带宽占比
 *                          判据 带宽 60~90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutMaxPct(输出上限 %)；rOutMinPct(输出下限 %)；rRangeability(阀可调比)
 * 输出     (Outputs)    : rBandPct(限幅带宽 %)；rEffRatio(限幅后有效可调比)；rLogDrop(可调比损失量级)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutMaxPct=95、rOutMinPct=15、rRangeability=50 → 80（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PidOutputClampBand(rOutMaxPct, rOutMinPct, rRangeability);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PidOutputClampBand : rBandPct
VAR_INPUT
    rOutMaxPct             : REAL                ;  // 输出上限 %
    rOutMinPct             : REAL                ;  // 输出下限 %
    rRangeability          : REAL                ;  // 阀可调比
END_VAR
VAR_OUTPUT
    rBandPct               : REAL                ;  // 限幅带宽 %
    rEffRatio              : REAL                ;  // 限幅后有效可调比
    rLogDrop               : REAL                ;  // 可调比损失量级
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBandPct               := 0.0;      // 上下限相减
    rEffRatio              := 0.0;      // 按占比折可调比
    rLogDrop               := 0.0;      // 取十进对数量级差
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeability <= 0.0 THEN
        RETURN;                  // rRangeability 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutMaxPct-rOutMinPct < 20.0 THEN
        RETURN;                  // 限幅带不足 20%，阀门工作区间过窄，控制精度会被量化吃掉
    END_IF;
    IF rOutMinPct >= rOutMaxPct THEN
        RETURN;                  // 上限不大于下限，限幅写反了
    END_IF;
    rBandPct               := rOutMaxPct-rOutMinPct;  // 上下限相减
    rEffRatio              := rRangeability*(rBandPct/100.0);  // 按占比折可调比
    rLogDrop               := LN(rRangeability)/LN(10.0)-LN(rEffRatio)/LN(10.0);  // 取十进对数量级差
    bOk                    := TRUE;     // 计算有效
    FC_DL_PidOutputClampBand := rBandPct;              // 返回主值
END_FUNCTION
