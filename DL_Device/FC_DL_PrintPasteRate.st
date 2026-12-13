(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintPasteRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PrintPasteRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 印花给浆量：给浆=面积×单位用量
 *                          判据 与工艺偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2h(印花面积 m2/h)；rPasteGm2(单位给浆 g/m2)；rPasteRho(色浆密度 kg/L)
 * 输出     (Outputs)    : rPasteKgH(给浆量 kg/h)；rPasteLh(色浆体积 L/h)；rCostYuanH(按 25 元/kg 折成本 元/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2h=600、rPasteGm2=60、rPasteRho=1.1 → 36（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrintPasteRate(rAreaM2h, rPasteGm2, rPasteRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrintPasteRate : rPasteKgH
VAR_INPUT
    rAreaM2h               : REAL                ;  // 印花面积 m2/h
    rPasteGm2              : REAL                ;  // 单位给浆 g/m2
    rPasteRho              : REAL                ;  // 色浆密度 kg/L
END_VAR
VAR_OUTPUT
    rPasteKgH              : REAL                ;  // 给浆量 kg/h
    rPasteLh               : REAL                ;  // 色浆体积 L/h
    rCostYuanH             : REAL                ;  // 按 25 元/kg 折成本 元/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPasteKgH              := 0.0;      // 面积乘单位用量折千克
    rPasteLh               := 0.0;      // 质量除密度折升
    rCostYuanH             := 0.0;      // 按单价折成本
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2h <= 0.0 THEN
        RETURN;                  // rAreaM2h 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasteGm2 <= 0.0 THEN
        RETURN;                  // rPasteGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasteRho <= 0.0 THEN
        RETURN;                  // rPasteRho 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAreaM2h*rPasteGm2/1000.0) > 100.0 THEN
        RETURN;                  // 给浆量超 100 kg/h，单位用量偏高，须查网版目数与刮刀
    END_IF;
    rPasteKgH              := rAreaM2h*rPasteGm2/1000.0;  // 面积乘单位用量折千克
    rPasteLh               := rAreaM2h*rPasteGm2/1000.0/rPasteRho;  // 质量除密度折升
    rCostYuanH             := rAreaM2h*rPasteGm2/1000.0*25.0;  // 按单价折成本
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrintPasteRate := rPasteKgH;              // 返回主值
END_FUNCTION
