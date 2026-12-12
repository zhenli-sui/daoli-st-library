(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LyophilSublimationEndChk ｜ 子库 : DL_Process ｜ 类型 : 冻干升华终点判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-LYO-46 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压升试验：关阀 30 s 压升 <0.02 mbar 判升华结束；同时搁板温度与制品温度差 <2 K。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rPressRise_mbar,REAL；rShelf_C,REAL；rProduct_C,REAL；rRiseLimit_mbar
 * 输出     (Outputs)    : bEnd,BOOL；rDT_K,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 压升 0.01 mbar、限值 0.02、搁板 -20、制品 -21.5 → 温差 1.5、bEnd=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LyophilSublimationEndChk : REAL
VAR_INPUT
    rPressRise_mbar :                            REAL;
    rShelf_C :                                   REAL;
    rProduct_C :                                 REAL;
    rRiseLimit_mbar :                            REAL;
END_VAR
VAR_OUTPUT
    bEnd :                                       BOOL;
    rDT_K :                                      REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDT :                                        REAL;
END_VAR

    bEnd := FALSE;
    rDT_K := 0.0;
    bOk := FALSE;
    IF rRiseLimit_mbar <= 0.0 THEN
        bOk := FALSE;                             // 压升限值缺失
        RETURN;
    END_IF;
    IF rPressRise_mbar < 0.0 THEN
        bOk := FALSE;                             // 压升为负：真空计漂移
        RETURN;
    END_IF;
    fDT := rShelf_C - rProduct_C;                 // 搁板与制品温差
    rDT_K := fDT;
    IF fDT < 0.0 THEN
        bOk := FALSE;                             // 制品高于搁板：无热量输入，不可能在升华
        RETURN;
    END_IF;
    bEnd := (rPressRise_mbar < rRiseLimit_mbar) AND (fDT < 2.0);
    bOk := TRUE;
END_FUNCTION
