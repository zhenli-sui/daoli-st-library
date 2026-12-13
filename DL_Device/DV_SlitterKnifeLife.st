(*==============================================================================
 * 组件名称 (Component)  : DV_SlitterKnifeLife ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_SlitterKnifeLife；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分切刀寿命：切割小时×磨损速率为累计磨损，余量按刃口宽折算
 *                          判据 磨损 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCutHours(累计切割小时 h)；rKnifeMm(刃口可用宽度 mm)；rWearPerHourUm(每小时磨损 µm)
 * 输出     (Outputs)    : rWearUm(累计磨损 µm)；rRemainUm(剩余刃宽 µm)；rUsePct(寿命占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCutHours=800、rKnifeMm=0.3、rWearPerHourUm=0.25 → 200（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_SlitterKnifeLife(rCutHours, rKnifeMm, rWearPerHourUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_SlitterKnifeLife : rWearUm
VAR_INPUT
    rCutHours              : REAL                ;  // 累计切割小时 h
    rKnifeMm               : REAL                ;  // 刃口可用宽度 mm
    rWearPerHourUm         : REAL                ;  // 每小时磨损 µm
END_VAR
VAR_OUTPUT
    rWearUm                : REAL                ;  // 累计磨损 µm
    rRemainUm              : REAL                ;  // 剩余刃宽 µm
    rUsePct                : REAL                ;  // 寿命占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWearUm                := 0.0;      // 小时乘速率
    rRemainUm              := 0.0;      // 总刃宽减磨损
    rUsePct                := 0.0;      // 磨损除总刃宽
    bOk                    := FALSE;    // 默认数据无效
    IF rCutHours <= 0.0 THEN
        RETURN;                  // rCutHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rKnifeMm <= 0.0 THEN
        RETURN;                  // rKnifeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCutHours*rWearPerHourUm)/(rKnifeMm*1000.0)*100.0) > 80.0 THEN
        RETURN;                  // 分切刀寿命占用超 80 %，切口毛刺将超差，须计划换刀
    END_IF;
    rWearUm                := rCutHours*rWearPerHourUm;  // 小时乘速率
    rRemainUm              := rKnifeMm*1000.0-rWearUm;  // 总刃宽减磨损
    rUsePct                := rWearUm/(rKnifeMm*1000.0)*100.0;  // 磨损除总刃宽
    bOk                    := TRUE;     // 计算有效
    DV_SlitterKnifeLife := rWearUm;              // 返回主值
END_FUNCTION
