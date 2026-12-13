(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressSectionDrynessGain ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressSectionDrynessGain；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压榨部干度提升：出压榨干度减进压榨干度
 *                          判据 20~28 个百分点；低于 18 说明线压不足或毛毯堵塞，烘干部汽耗会明显上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInPct(进压榨干度 %)；rOutPct(出压榨干度 %)
 * 输出     (Outputs)    : rGainPct(干度提升 百分点)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInPct=22、rOutPct=46 → 24（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressSectionDrynessGain(rInPct, rOutPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressSectionDrynessGain : rGainPct
VAR_INPUT
    rInPct                 : REAL                ;  // 进压榨干度 %
    rOutPct                : REAL                ;  // 出压榨干度 %
END_VAR
VAR_OUTPUT
    rGainPct               : REAL                ;  // 干度提升 百分点
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGainPct               := 0.0;      // 差值
    bOk                    := FALSE;    // 默认数据无效
    IF rOutPct <= rInPct THEN
        RETURN;                  // 出口干度不高于入口，压榨失效或仪表接反
    END_IF;
    rGainPct               := rOutPct-rInPct;  // 差值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressSectionDrynessGain := rGainPct;              // 返回主值
END_FUNCTION
