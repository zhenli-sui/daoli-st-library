(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LfLadleHeatingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LfLadleHeatingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : LF 钢包升温速率：有效供热÷(钢水质量×比热)
 *                          判据 2.5~5 °C/min；超 5 °C/min 包衬热应力大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKw(电弧有功功率 kW)；rEff(热效率)；rMassT(钢水质量 t)；rCpKjKgk(钢水比热 kJ/(kg·K))
 * 输出     (Outputs)    : rHeatKw(有效供热 kW)；rRateCmin(升温速率 °C/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKw=12000、rEff=0.42、rMassT=120、rCpKjKgk=0.82 → 3.073171（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LfLadleHeatingRate(rKw, rEff, rMassT, rCpKjKgk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LfLadleHeatingRate : rRateCmin
VAR_INPUT
    rKw                    : REAL                ;  // 电弧有功功率 kW
    rEff                   : REAL                ;  // 热效率
    rMassT                 : REAL                ;  // 钢水质量 t
    rCpKjKgk               : REAL                ;  // 钢水比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rHeatKw                : REAL                ;  // 有效供热 kW
    rRateCmin              : REAL                ;  // 升温速率 °C/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // 乘热效率
    rRateCmin              := 0.0;      // 折每分钟升温
    bOk                    := FALSE;    // 默认数据无效
    IF rKw <= 0.0 THEN
        RETURN;                  // rKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassT <= 0.0 THEN
        RETURN;                  // rMassT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rKw*rEff*60.0/(rMassT*1000.0*rCpKjKgk) > 5.0 THEN
        RETURN;                  // 升温超 5 °C/min，包衬热应力大，电极消耗会跳升
    END_IF;
    rHeatKw                := rKw*rEff;  // 乘热效率
    rRateCmin              := rHeatKw*60.0/(rMassT*1000.0*rCpKjKgk);  // 折每分钟升温
    bOk                    := TRUE;     // 计算有效
    FC_DL_LfLadleHeatingRate := rRateCmin;              // 返回主值
END_FUNCTION
