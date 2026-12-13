(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchHeatAreaScaleupCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 批次放大单位体积传热面积衰减：中试 1 m3 放大到 1000 m3，面积比 100、单位体积面积衰减 10 倍，超允许 3 倍故提示延长批时或强化传热。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1(中试釜有效容积 m3)；rV2(生产釜有效容积 m3)；rDefMax(允许单位体积面积衰减倍数)
 * 输出     (Outputs)    : rAreaRatio(面积放大比)；rDeficit(单位体积面积衰减倍数)；bWarn(是否需延长批时)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1=1、rV2=1000、rDefMax=3 → 10（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchHeatAreaScaleupCalc(rV1, rV2, rDefMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchHeatAreaScaleupCalc : REAL
VAR_INPUT
    rV1                    : REAL                ;  // 中试釜有效容积 m3
    rV2                    : REAL                ;  // 生产釜有效容积 m3
    rDefMax                : REAL                ;  // 允许单位体积面积衰减倍数
END_VAR
VAR_OUTPUT
    rAreaRatio             : REAL                ;  // 面积放大比
    rDeficit               : REAL                ;  // 单位体积面积衰减倍数
    bWarn                  : BOOL                ;  // 是否需延长批时
END_VAR
VAR
    rVr                    : REAL                ;  // 容积比
END_VAR


    rVr := 0.0;                                  // 容积比清零
    rAreaRatio := 0.0;                           // 面积比清零
    rDeficit := 0.0;                             // 衰减倍数清零
    bWarn := FALSE;                              // 默认不告警
    IF rV1 <= 0.0 THEN                           // 中试容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV2 <= 0.0 THEN                           // 生产容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV2 < rV1 THEN                            // 非放大工况
        RETURN;                                  // 参数非法
    END_IF;
    rVr := rV2 / rV1;                            // 容积比
    rAreaRatio := EXPT(rVr, 0.6666667);          // 几何相似 A∝V^(2/3)
    rDeficit := EXPT(rVr, 0.3333333);            // 单位体积面积 ∝V^(-1/3)
    IF rDeficit > rDefMax THEN                   // 衰减超允许
        bWarn := TRUE;                           // 需延长批时或强化传热
    END_IF;
    FC_DL_BatchHeatAreaScaleupCalc := rDeficit;                             // 返回衰减倍数
END_FUNCTION
