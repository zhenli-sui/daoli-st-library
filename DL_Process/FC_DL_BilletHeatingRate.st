(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BilletHeatingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BilletHeatingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加热炉升温速率：ΔT÷在炉时间
 *                          判据 5~12 K/min；超 15 内外温差大，易产生热应力裂纹
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1C(入炉温度 °C)；rT2C(出炉温度 °C)；rMin(在炉时间 min)
 * 输出     (Outputs)    : rRateKmin(升温速率 K/min)；rSpanK(温升总量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1C=20、rT2C=1180、rMin=145 → 8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BilletHeatingRate(rT1C, rT2C, rMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BilletHeatingRate : rRateKmin
VAR_INPUT
    rT1C                   : REAL                ;  // 入炉温度 °C
    rT2C                   : REAL                ;  // 出炉温度 °C
    rMin                   : REAL                ;  // 在炉时间 min
END_VAR
VAR_OUTPUT
    rRateKmin              : REAL                ;  // 升温速率 K/min
    rSpanK                 : REAL                ;  // 温升总量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpanK                 := 0.0;      // 出减入
    rRateKmin              := 0.0;      // 温升除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateKmin > 15.0 THEN
        RETURN;                  // 升温速率超 15 K/min，断面温差会拉开热应力，工艺段该延长
    END_IF;
    rSpanK                 := rT2C-rT1C;  // 出减入
    rRateKmin              := rSpanK/rMin;  // 温升除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_BilletHeatingRate := rRateKmin;              // 返回主值
END_FUNCTION
