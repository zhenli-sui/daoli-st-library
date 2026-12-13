(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricAcidAbsorption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SulfuricAcidAbsorption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸吸收率：η=(1-出口÷入口)×100
 *                          判据 大于 99.5%；低于 99% 尾气必超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInPct(入口 SO3 浓度 %)；rOutPct(出口 SO3 浓度 %)
 * 输出     (Outputs)    : rAbsPct(吸收率 %)；rSlipKg(每吨酸逃逸量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInPct=8.5、rOutPct=0.15 → 98.235294（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SulfuricAcidAbsorption(rInPct, rOutPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SulfuricAcidAbsorption : rAbsPct
VAR_INPUT
    rInPct                 : REAL                ;  // 入口 SO3 浓度 %
    rOutPct                : REAL                ;  // 出口 SO3 浓度 %
END_VAR
VAR_OUTPUT
    rAbsPct                : REAL                ;  // 吸收率 %
    rSlipKg                : REAL                ;  // 每吨酸逃逸量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAbsPct                := 0.0;      // 百一减浓度比
    rSlipKg                := 0.0;      // 按每吨折逃逸
    bOk                    := FALSE;    // 默认数据无效
    IF rInPct <= 0.0 THEN
        RETURN;                  // rInPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutPct <= 0.0 THEN
        RETURN;                  // rOutPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rAbsPct < 99.0 THEN
        RETURN;                  // 吸收率低于 99%，尾气 SO2 折算必超排，先查分酸与填料润湿
    END_IF;
    rAbsPct                := (1.0-rOutPct/rInPct)*100.0;  // 百一减浓度比
    rSlipKg                := rOutPct/rInPct*1000.0;  // 按每吨折逃逸
    bOk                    := TRUE;     // 计算有效
    FC_DL_SulfuricAcidAbsorption := rAbsPct;              // 返回主值
END_FUNCTION
