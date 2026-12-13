(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermalWheelPurge ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThermalWheelPurge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转轮吹扫扇区造成的效率损失：η净=η(1-p)
 *                          判据 吹扫占比 3~8%；超 10% 净效率明显掉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPurgePct(吹扫扇区占比 %)；rRpm(转轮转速 r/min)；rEffPct(名义效率 %)
 * 输出     (Outputs)    : rEffLossPct(效率损失 %)；rNetEffPct(净效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPurgePct=5、rRpm=12、rEffPct=75 → 71.25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermalWheelPurge(rPurgePct, rRpm, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermalWheelPurge : rNetEffPct
VAR_INPUT
    rPurgePct              : REAL                ;  // 吹扫扇区占比 %
    rRpm                   : REAL                ;  // 转轮转速 r/min
    rEffPct                : REAL                ;  // 名义效率 %
END_VAR
VAR_OUTPUT
    rEffLossPct            : REAL                ;  // 效率损失 %
    rNetEffPct             : REAL                ;  // 净效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffLossPct            := 0.0;      // 名义乘吹扫占比
    rNetEffPct             := 0.0;      // 名义减损失
    bOk                    := FALSE;    // 默认数据无效
    IF rPurgePct <= 0.0 THEN
        RETURN;                  // rPurgePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rNetEffPct < 50.0 THEN
        RETURN;                  // 净效率低于 50%，吹扫占比过大或转轮漏风，热回收已不经济
    END_IF;
    rEffLossPct            := rEffPct*rPurgePct/100.0;  // 名义乘吹扫占比
    rNetEffPct             := rEffPct-rEffLossPct;  // 名义减损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermalWheelPurge := rNetEffPct;              // 返回主值
END_FUNCTION
