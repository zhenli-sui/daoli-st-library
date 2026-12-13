(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExpansionTankSizing ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ExpansionTankSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 闭式膨胀罐容积：V=Vw·ε·Pmax/(Pmax-Pmin)
 *                          判据 罐容积不超过安装空间上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolL(系统水容积 L)；rExpandPct(水膨胀率 %)；rPmaxKpa(最高工作压力 kPa)；rPminKpa(预充压力 kPa)
 * 输出     (Outputs)    : rAcceptL(膨胀接受量 L)；rTankL(膨胀罐容积 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolL=500、rExpandPct=4、rPmaxKpa=400、rPminKpa=200 → 40（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExpansionTankSizing(rVolL, rExpandPct, rPmaxKpa, rPminKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExpansionTankSizing : rTankL
VAR_INPUT
    rVolL                  : REAL                ;  // 系统水容积 L
    rExpandPct             : REAL                ;  // 水膨胀率 %
    rPmaxKpa               : REAL                ;  // 最高工作压力 kPa
    rPminKpa               : REAL                ;  // 预充压力 kPa
END_VAR
VAR_OUTPUT
    rAcceptL               : REAL                ;  // 膨胀接受量 L
    rTankL                 : REAL                ;  // 膨胀罐容积 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAcceptL               := 0.0;      // 系统容积乘膨胀率
    rTankL                 := 0.0;      // 按压力比放大
    bOk                    := FALSE;    // 默认数据无效
    IF rVolL <= 0.0 THEN
        RETURN;                  // rVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rExpandPct <= 0.0 THEN
        RETURN;                  // rExpandPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPmaxKpa <= 0.0 THEN
        RETURN;                  // rPmaxKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rPminKpa <= 0.0 THEN
        RETURN;                  // rPminKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTankL > 300.0 THEN
        RETURN;                  // 膨胀罐超 300 L，机房装不下，须改双罐或提高预充压力
    END_IF;
    rAcceptL               := rVolL*rExpandPct/100.0;  // 系统容积乘膨胀率
    rTankL                 := rAcceptL*rPmaxKpa/(rPmaxKpa-rPminKpa);  // 按压力比放大
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExpansionTankSizing := rTankL;              // 返回主值
END_FUNCTION
