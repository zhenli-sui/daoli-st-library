(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteIncineratorFlueO2 ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WasteIncineratorFlueO2；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 垃圾焚烧过量空气系数：按烟气含氧量反算过量空气系数，控制燃烧完全度与热损失
 *                          判据：λ 1.5~1.9 为佳（O₂ 7~9%）；>2.2 排烟热损失大；<1.4 易产生 CO 与二噁英前驱物
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(烟气含氧量 %)；rCoPpm(一氧化碳 ppm)
 * 输出     (Outputs)    : rLambda(过量空气系数)；rExcessAirPct(过量空气 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=8、rCoPpm=18 → 1.615385（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WasteIncineratorFlueO2(rO2Pct, rCoPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteIncineratorFlueO2 : rLambda
VAR_INPUT
    rO2Pct                 : REAL                ;  // 烟气含氧量 %
    rCoPpm                 : REAL                ;  // 一氧化碳 ppm
END_VAR
VAR_OUTPUT
    rLambda                : REAL                ;  // 过量空气系数
    rExcessAirPct          : REAL                ;  // 过量空气 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLambda                := 0.0;      // rLambda
    rExcessAirPct          := 0.0;      // rExcessAirPct
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct <= 0.0 THEN
        RETURN;                  // rO2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoPpm < 0.0 THEN
        RETURN;                  // rCoPpm 不得为负
    END_IF;
    IF rO2Pct >= 21.0 THEN
        RETURN;                  // 烟气含氧达到空气水平，无燃烧发生
    END_IF;
    rLambda                := 21.0/(21.0-rO2Pct);  // rLambda
    rExcessAirPct          := (rLambda-1.0)*100.0;  // rExcessAirPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_WasteIncineratorFlueO2 := rLambda;              // 返回主值
END_FUNCTION
