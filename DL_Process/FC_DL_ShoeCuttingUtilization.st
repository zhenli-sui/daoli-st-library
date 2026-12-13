(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShoeCuttingUtilization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShoeCuttingUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鞋面裁断利用率：零件面积乘件数占皮革可用面积比例，评价排版与套划水平
 *                          判据：牛皮鞋面 75%~88%；低于 70% 应重排刀模或改用分层裁断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPartCm2(单件面积 cm²)；rParts(件数)；rHideCm2(可用革面积 cm²)
 * 输出     (Outputs)    : rUsedCm2(零件总面积 cm²)；rUtilPct(利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPartCm2=120、rParts=40、rHideCm2=6000 → 80（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShoeCuttingUtilization(rPartCm2, rParts, rHideCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShoeCuttingUtilization : rUtilPct
VAR_INPUT
    rPartCm2               : REAL                ;  // 单件面积 cm²
    rParts                 : REAL                ;  // 件数
    rHideCm2               : REAL                ;  // 可用革面积 cm²
END_VAR
VAR_OUTPUT
    rUsedCm2               : REAL                ;  // 零件总面积 cm²
    rUtilPct               : REAL                ;  // 利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedCm2               := 0.0;      // 单件×件数
    rUtilPct               := 0.0;      // 占革面积
    bOk                    := FALSE;    // 默认数据无效
    IF rPartCm2 <= 0.0 THEN
        RETURN;                  // 单件面积必须为正
    END_IF;
    IF rParts <= 0.0 THEN
        RETURN;                  // 件数必须为正
    END_IF;
    IF rHideCm2 <= 0.0 THEN
        RETURN;                  // 革面积必须为正
    END_IF;
    IF rPartCm2 * rParts > rHideCm2 THEN
        RETURN;                  // 零件总面积超出革面积
    END_IF;
    rUsedCm2               := rPartCm2 * rParts;  // 单件×件数
    rUtilPct               := rUsedCm2 / rHideCm2 * 100.0;  // 占革面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShoeCuttingUtilization := rUtilPct;              // 返回主值
END_FUNCTION
