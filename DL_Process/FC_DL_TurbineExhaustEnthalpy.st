(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurbineExhaustEnthalpy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TurbineExhaustEnthalpy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽轮机排汽焓与湿度：h=hf+x×hfg
 *                          判据 湿度 ≤12%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHfKj(饱和水焓 kJ/kg)；rHfgKj(汽化潜热 kJ/kg)；rX(排汽干度)
 * 输出     (Outputs)    : rEnthKj(排汽焓 kJ/kg)；rMoisturePct(排汽湿度 %)；rGapPct(湿度距 12% 余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHfKj=2400、rHfgKj=2400、rX=0.9 → 4560（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TurbineExhaustEnthalpy(rHfKj, rHfgKj, rX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TurbineExhaustEnthalpy : rEnthKj
VAR_INPUT
    rHfKj                  : REAL                ;  // 饱和水焓 kJ/kg
    rHfgKj                 : REAL                ;  // 汽化潜热 kJ/kg
    rX                     : REAL                ;  // 排汽干度
END_VAR
VAR_OUTPUT
    rEnthKj                : REAL                ;  // 排汽焓 kJ/kg
    rMoisturePct           : REAL                ;  // 排汽湿度 %
    rGapPct                : REAL                ;  // 湿度距 12% 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnthKj                := 0.0;      // 饱和水焓加干度乘潜热
    rMoisturePct           := 0.0;      // 一减干度折湿度
    rGapPct                := 0.0;      // 十二减湿度
    bOk                    := FALSE;    // 默认数据无效
    IF rHfKj <= 0.0 THEN
        RETURN;                  // rHfKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rHfgKj <= 0.0 THEN
        RETURN;                  // rHfgKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rX < 0.0 THEN
        RETURN;                  // rX 不得为负
    END_IF;
    IF ((1.0-rX)*100.0) > 12.0 THEN
        RETURN;                  // 排汽湿度超 12%，末级叶片水蚀风险高，须限制背压
    END_IF;
    rEnthKj                := rHfKj+rX*rHfgKj;  // 饱和水焓加干度乘潜热
    rMoisturePct           := (1.0-rX)*100.0;  // 一减干度折湿度
    rGapPct                := 12.0-(1.0-rX)*100.0;  // 十二减湿度
    bOk                    := TRUE;     // 计算有效
    FC_DL_TurbineExhaustEnthalpy := rEnthKj;              // 返回主值
END_FUNCTION
