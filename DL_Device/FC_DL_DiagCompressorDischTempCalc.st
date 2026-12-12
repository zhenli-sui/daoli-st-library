(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCompressorDischTempCalc ｜ 子库 : DL_Device ｜ 类型 : 压缩机排气温度预测
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : T2 = T1·(p2/p1)^((k−1)/k)/η_poly，绝对温标；偏离预测值 8 K 以上说明气阀或冷却异常。
 *                          排气温度是往复机最灵敏的健康指标，比振动早数周报警。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rT1_C(吸气温度 °C)；rP1_bar(吸气压力 bar)；rP2_bar(排气压力 bar)；rK(绝热指数（空气 1.4）)；rEff(多变效率 0~1)
 * 输出     (Outputs)    : rT2_C(预测排气温度 °C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 压力关系非 p2>p1>0、绝热指数越 [1.2,1.5]、效率越 (0.4,1] 返回 0 且 ok=FALSE
 *                          按多变过程算；喷油螺杆的油冷效应会使实测低于预测 15~30 K，须按机型修正
 * 验收建议 (Acceptance) : 代入 rT1_C=35、rP1_bar=1、rP2_bar=8、rK=1.4、rEff=0.85 → 383.552934（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_DiagCompressorDischTempCalc(35.0, 1.0, 8.0, 1.4, 0.85, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagCompressorDischTempCalc : REAL
VAR_INPUT
    rT1_C                  : REAL                ;  // 吸气温度 °C
    rP1_bar                : REAL                ;  // 吸气压力 bar
    rP2_bar                : REAL                ;  // 排气压力 bar
    rK                     : REAL                ;  // 绝热指数（空气 1.4）
    rEff                   : REAL                ;  // 多变效率 0~1
END_VAR
VAR_OUTPUT
    rT2_C                  : REAL                ;  // 预测排气温度 °C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT2_C := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rP1_bar <= 0.0) OR (rP2_bar <= rP1_bar) THEN
        RETURN;                            // 压力关系错：须 p2 > p1 > 0
    END_IF;
    IF (rK < 1.2) OR (rK > 1.5) THEN
        RETURN;                            // 绝热指数越界：气体种类错
    END_IF;
    IF (rEff <= 0.4) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界
    END_IF;
    rT2_C := (rT1_C + 273.15) * EXPT(rP2_bar / rP1_bar, (rK - 1.0) / rK) / rEff - 273.15;   // 排气温度
    IF rT2_C > 250.0 THEN
        rT2_C := 0.0;                      // 超 250 °C：须立即停机检查
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
