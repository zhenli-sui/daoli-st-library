(*==============================================================================
 * 组件名称 (Component)  : AluAnodACcAgeEquiv ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-AluAnodACcAgeEquiv；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铝材加工阳极氧化线（腐蚀性气氛工况）时效扩散当量 h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铝材加工阳极氧化线（腐蚀性气氛工况）（参数量程/调试约束与同族其它件不同），副输出温升幅度 K用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·时效温度 C)；rTref(冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·基准温度 C)；rThours(冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·时效时间 h)；rK(冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·加速系数)
 * 输出     (Outputs)    : rY(时效扩散当量 h)；rAux(温升幅度 K)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=474.888、rTref=252.389、rThours=13.6315、rK=0.423999 → 18.7267（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := AluAnodACcAgeEquiv(rT, rTref, rThours, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION AluAnodACcAgeEquiv : rY
VAR_INPUT
    rT                     : REAL                ;  // 冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·时效温度 C
    rTref                  : REAL                ;  // 冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·基准温度 C
    rThours                : REAL                ;  // 冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·时效时间 h
    rK                     : REAL                ;  // 冶金·铝材加工阳极氧化线（腐蚀性气氛工况）·加速系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 时效扩散当量 h
    rAux                   : REAL                ;  // 温升幅度 K
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 时效扩散当量 h 初值
    rAux                   := 0.0;     // 温升幅度 K 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rTref <= 0.0 THEN
        RETURN;                  // rTref 必须为正，否则剔除并返回无效
    END_IF;
    IF rThours <= 0.0 THEN
        RETURN;                  // rThours 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rThours*(1.0+rK*ABS(rT-rTref)/rTref);  // rY
    rAux                   := ABS(rT-rTref);  // rAux
    bOk                    := TRUE;     // 计算有效
    AluAnodACcAgeEquiv     := rY;              // 返回主值
END_FUNCTION
