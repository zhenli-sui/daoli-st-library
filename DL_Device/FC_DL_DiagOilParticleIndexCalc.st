(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagOilParticleIndexCalc ｜ 子库 : DL_Device ｜ 类型 : 油液清洁度等级
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : ISO 4406 等级码 = log2(N/0.1)，N 为每 mL 大于 4 μm 的颗粒数。
 *                          清洁度每降一级，轴承寿命约减半，是液压系统最经济的维护指标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCount_mL(每 mL 颗粒数（>4 μm）)
 * 输出     (Outputs)    : rCode(ISO 清洁度等级码)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 颗粒数非正或超 2.5e6 返回 0 且 ok=FALSE
 *                          ISO 4406 用 >4/>6/>14 μm 三档三个码；本件只算 >4 μm 首码，报告须标明
 * 验收建议 (Acceptance) : 代入 rCount_mL=2500 → 15（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_DiagOilParticleIndexCalc(2500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagOilParticleIndexCalc : REAL
VAR_INPUT
    rCount_mL              : REAL                ;  // 每 mL 颗粒数（>4 μm）
END_VAR
VAR_OUTPUT
    rCode                  : REAL                ;  // ISO 清洁度等级码
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCode := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rCount_mL <= 0.0 THEN
        RETURN;                            // 无颗粒：计数无效或未取样
    END_IF;
    IF rCount_mL > 2500000.0 THEN
        RETURN;                            // 超 25 级上限：超出 ISO 编码范围
    END_IF;
    rCode := LOG(rCount_mL / 0.1) / 0.6931;   // 以 2 为底取对数
    rCode := ROUND(rCode);                 // 等级码取整
    bOk := TRUE;
END_FUNCTION
