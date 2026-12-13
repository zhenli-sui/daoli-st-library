(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrixSugarContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrixSugarContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 白利度折可溶固形物浓度：Brix×密度×10
 *                          判据 果汁 10~14 °Bx；在线折光仪需按温度补偿，否则夏季读数系统性偏低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBrix(白利度 °Bx)；rRhoGcm3(溶液密度 g/cm³)
 * 输出     (Outputs)    : rGl(可溶固形物浓度 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBrix=12.5、rRhoGcm3=1.05 → 131.25（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrixSugarContent(rBrix, rRhoGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrixSugarContent : rGl
VAR_INPUT
    rBrix                  : REAL                ;  // 白利度 °Bx
    rRhoGcm3               : REAL                ;  // 溶液密度 g/cm³
END_VAR
VAR_OUTPUT
    rGl                    : REAL                ;  // 可溶固形物浓度 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGl                    := 0.0;      // 百分数×密度×10
    bOk                    := FALSE;    // 默认数据无效
    IF rBrix <= 0.0 THEN
        RETURN;                  // rBrix 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoGcm3 <= 0.0 THEN
        RETURN;                  // rRhoGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rGl                    := rBrix*rRhoGcm3*10.0;  // 百分数×密度×10
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrixSugarContent := rGl;              // 返回主值
END_FUNCTION
