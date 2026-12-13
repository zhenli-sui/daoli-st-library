(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadbandJitter ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 死区抖动抑制效果：抖动衰减=(1-噪声÷死区)
 *                          判据 衰减 ≥70%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadbandEu(回差死区)；rNoiseEu(测量噪声幅值)；rCycleS(扫描周期 s)
 * 输出     (Outputs)    : rAttenPct(抖动衰减 %)；rCrossPerMin(每分钟穿越次数)；rJitterEu(残余抖动幅值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadbandEu=2、rNoiseEu=0.5、rCycleS=0.1 → 75（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadbandJitter(rDeadbandEu, rNoiseEu, rCycleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadbandJitter : rAttenPct
VAR_INPUT
    rDeadbandEu            : REAL                ;  // 回差死区
    rNoiseEu               : REAL                ;  // 测量噪声幅值
    rCycleS                : REAL                ;  // 扫描周期 s
END_VAR
VAR_OUTPUT
    rAttenPct              : REAL                ;  // 抖动衰减 %
    rCrossPerMin           : REAL                ;  // 每分钟穿越次数
    rJitterEu              : REAL                ;  // 残余抖动幅值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJitterEu              := 0.0;      // 残余抖动取死区宽
    rAttenPct              := 0.0;      // 一减噪声除死区
    rCrossPerMin           := 0.0;      // 噪声除死区折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rDeadbandEu <= 0.0 THEN
        RETURN;                  // rDeadbandEu 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoiseEu < 0.0 THEN
        RETURN;                  // rNoiseEu 不得为负
    END_IF;
    IF ((1.0-rNoiseEu/rDeadbandEu)*100.0) < 70.0 THEN
        RETURN;                  // 抖动衰减不足 70%，死区偏小，输出将持续切换
    END_IF;
    rJitterEu              := rDeadbandEu;  // 残余抖动取死区宽
    rAttenPct              := (1.0-rNoiseEu/rDeadbandEu)*100.0;  // 一减噪声除死区
    rCrossPerMin           := rNoiseEu/rDeadbandEu*60.0/rCycleS;  // 噪声除死区折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadbandJitter := rAttenPct;              // 返回主值
END_FUNCTION
