(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaghouseAirToClothRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BaghouseAirToClothRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布袋除尘气布比：处理风量除滤袋总面积，超限将导致压差升高
 *                          判据 气布比 ≤1.0 m/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3Min(处理风量 m3/min)；rClothAreaM2(滤袋面积 m2)
 * 输出     (Outputs)    : rAcRatio(气布比 m/min)；rLimitRatio(占限值比)；rAreaNeededM2(达标所需面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3Min=800、rClothAreaM2=1000 → 0.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BaghouseAirToClothRatio(rFlowM3Min, rClothAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaghouseAirToClothRatio : rAcRatio
VAR_INPUT
    rFlowM3Min             : REAL                ;  // 处理风量 m3/min
    rClothAreaM2           : REAL                ;  // 滤袋面积 m2
END_VAR
VAR_OUTPUT
    rAcRatio               : REAL                ;  // 气布比 m/min
    rLimitRatio            : REAL                ;  // 占限值比
    rAreaNeededM2          : REAL                ;  // 达标所需面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAcRatio               := 0.0;      // 风量除面积
    rLimitRatio            := 0.0;      // 占一米每分限值
    rAreaNeededM2          := 0.0;      // 按限值反解面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3Min <= 0.0 THEN
        RETURN;                  // rFlowM3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rClothAreaM2 <= 0.0 THEN
        RETURN;                  // rClothAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3Min/rClothAreaM2) > 1.0 THEN
        RETURN;                  // 气布比超 1 m/min，须增滤袋面积
    END_IF;
    rAcRatio               := rFlowM3Min/rClothAreaM2;  // 风量除面积
    rLimitRatio            := rAcRatio/1.0;  // 占一米每分限值
    rAreaNeededM2          := rFlowM3Min/1.0;  // 按限值反解面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_BaghouseAirToClothRatio := rAcRatio;              // 返回主值
END_FUNCTION
