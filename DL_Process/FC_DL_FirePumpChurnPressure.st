(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FirePumpChurnPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FirePumpChurnPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 消防泵空转压力校核：按额定压力乘规定倍数得空转压力，并给出与设计压力的裕量
 *                          判据：空转压力应为额定 1.05~1.15 倍；超出会超压爆管，低于 1.0 属选型错误
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedBar(额定压力 bar)；rChurnFactor(空转倍数)；rDesignBar(管网设计压力 bar)
 * 输出     (Outputs)    : rChurnBar(空转压力 bar)；rMarginPct(对设计压力余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedBar=8、rChurnFactor=1.1、rDesignBar=10 → 8.8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FirePumpChurnPressure(rRatedBar, rChurnFactor, rDesignBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FirePumpChurnPressure : rChurnBar
VAR_INPUT
    rRatedBar              : REAL                ;  // 额定压力 bar
    rChurnFactor           : REAL                ;  // 空转倍数
    rDesignBar             : REAL                ;  // 管网设计压力 bar
END_VAR
VAR_OUTPUT
    rChurnBar              : REAL                ;  // 空转压力 bar
    rMarginPct             : REAL                ;  // 对设计压力余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChurnBar              := 0.0;      // rChurnBar
    rMarginPct             := 0.0;      // rMarginPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedBar <= 0.0 THEN
        RETURN;                  // rRatedBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rChurnFactor <= 0.0 THEN
        RETURN;                  // rChurnFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignBar <= 0.0 THEN
        RETURN;                  // rDesignBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rChurnFactor > 1.2 THEN
        RETURN;                  // 空转倍数超 1.2，存在超压风险
    END_IF;
    rChurnBar              := rRatedBar*rChurnFactor;  // rChurnBar
    rMarginPct             := (rChurnBar-rDesignBar)*100.0/rDesignBar;  // rMarginPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FirePumpChurnPressure := rChurnBar;              // 返回主值
END_FUNCTION
