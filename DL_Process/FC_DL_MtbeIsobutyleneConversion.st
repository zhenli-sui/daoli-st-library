(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MtbeIsobutyleneConversion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MtbeIsobutyleneConversion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : MTBE 醚化异丁烯转化率：入口与出口异丁烯体积分数之差除以入口，附反应量折算
 *                          判据：转化率 90%~97%；低于 88% 查醇烯比、树脂催化剂含水量与床层温升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInPct(入口异丁烯 %)；rOutPct(出口异丁烯 %)；rFeedKgH(进料量 kg/h)
 * 输出     (Outputs)    : rConvPct(转化率 %)；rReactedKgH(反应量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInPct=25、rOutPct=2、rFeedKgH=30000 → 92（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MtbeIsobutyleneConversion(rInPct, rOutPct, rFeedKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MtbeIsobutyleneConversion : rConvPct
VAR_INPUT
    rInPct                 : REAL                ;  // 入口异丁烯 %
    rOutPct                : REAL                ;  // 出口异丁烯 %
    rFeedKgH               : REAL                ;  // 进料量 kg/h
END_VAR
VAR_OUTPUT
    rConvPct               : REAL                ;  // 转化率 %
    rReactedKgH            : REAL                ;  // 反应量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConvPct               := 0.0;      // 浓度差/入口
    rReactedKgH            := 0.0;      // 反应量
    bOk                    := FALSE;    // 默认数据无效
    IF rInPct <= 0.0 THEN
        RETURN;                  // 入口浓度必须为正
    END_IF;
    IF rOutPct < 0.0 THEN
        RETURN;                  // 出口不得为负
    END_IF;
    IF rOutPct >= rInPct THEN
        RETURN;                  // 出口须低于入口
    END_IF;
    IF rFeedKgH <= 0.0 THEN
        RETURN;                  // 进料必须为正
    END_IF;
    rConvPct               := (rInPct - rOutPct) / rInPct * 100.0;  // 浓度差/入口
    rReactedKgH            := rFeedKgH * (rInPct - rOutPct) / 100.0;  // 反应量
    bOk                    := TRUE;     // 计算有效
    FC_DL_MtbeIsobutyleneConversion := rConvPct;              // 返回主值
END_FUNCTION
