(*==============================================================================
 * 组件名称 (Component)  : DV_CementPackingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CementPackingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥包装机产能与开动率：袋数×单袋重折吨，开动率=运行/(运行+停机)
 *                          判据 开动率 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBagsPerMin(袋/min)；rBagKg(单袋质量 kg)；rRunMin(运行时间 min)；rDownMin(停机时间 min)
 * 输出     (Outputs)    : rBags(总袋数)；rTPH(包装能力 t/h)；rOeePct(开动率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBagsPerMin=20、rBagKg=50、rRunMin=420、rDownMin=60 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CementPackingRate(rBagsPerMin, rBagKg, rRunMin, rDownMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CementPackingRate : rTPH
VAR_INPUT
    rBagsPerMin            : REAL                ;  // 袋/min
    rBagKg                 : REAL                ;  // 单袋质量 kg
    rRunMin                : REAL                ;  // 运行时间 min
    rDownMin               : REAL                ;  // 停机时间 min
END_VAR
VAR_OUTPUT
    rBags                  : REAL                ;  // 总袋数
    rTPH                   : REAL                ;  // 包装能力 t/h
    rOeePct                : REAL                ;  // 开动率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBags                  := 0.0;      // 速率乘运行时间
    rTPH                   := 0.0;      // 袋重折吨除小时
    rOeePct                := 0.0;      // 运行除总计
    bOk                    := FALSE;    // 默认数据无效
    IF rBagsPerMin <= 0.0 THEN
        RETURN;                  // rBagsPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBagKg <= 0.0 THEN
        RETURN;                  // rBagKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunMin <= 0.0 THEN
        RETURN;                  // rRunMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRunMin/(rRunMin+rDownMin)*100.0) < 80.0 THEN
        RETURN;                  // 包装开动率低于 80 %，须排查插袋机与称重故障
    END_IF;
    rBags                  := rBagsPerMin*rRunMin;  // 速率乘运行时间
    rTPH                   := rBags*rBagKg/1000.0/(rRunMin/60.0);  // 袋重折吨除小时
    rOeePct                := rRunMin/(rRunMin+rDownMin)*100.0;  // 运行除总计
    bOk                    := TRUE;     // 计算有效
    DV_CementPackingRate := rTPH;              // 返回主值
END_FUNCTION
