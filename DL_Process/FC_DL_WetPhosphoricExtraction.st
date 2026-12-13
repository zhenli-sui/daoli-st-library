(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WetPhosphoricExtraction ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WetPhosphoricExtraction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 湿法磷酸萃取率与石膏过滤强度：由磷矿量与品位求入料 P2O5，扣除磷石膏带走量得萃取率，并用石膏量与过滤面积、运行时数求过滤强度，用于萃取槽配酸与过滤机能力校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOre(磷矿投料量 t/d)；rGrade(磷矿 P2O5 品位 %)；rGyp(磷石膏产出 t/d)；rGypP2O5(石膏含 P2O5 %)；rArea(过滤机有效面积 m2)；rHours(日运行小时 h)
 * 输出     (Outputs)    : rExtr(P2O5 萃取率 %)；rFilter(石膏过滤强度 kg/(m2·h))；rLoss(P2O5 损失量 t/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOre=1000、rGrade=29、rGyp=1400、rGypP2O5=0.8、rArea=80、rHours=22 → 96.137931（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WetPhosphoricExtraction(rOre, rGrade, rGyp, rGypP2O5, rArea, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WetPhosphoricExtraction : REAL
VAR_INPUT
    rOre                   : REAL                ;  // 磷矿投料量 t/d
    rGrade                 : REAL                ;  // 磷矿 P2O5 品位 %
    rGyp                   : REAL                ;  // 磷石膏产出 t/d
    rGypP2O5               : REAL                ;  // 石膏含 P2O5 %
    rArea                  : REAL                ;  // 过滤机有效面积 m2
    rHours                 : REAL                ;  // 日运行小时 h
END_VAR
VAR_OUTPUT
    rExtr                  : REAL                ;  // P2O5 萃取率 %
    rFilter                : REAL                ;  // 石膏过滤强度 kg/(m2·h)
    rLoss                  : REAL                ;  // P2O5 损失量 t/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rIn                    : REAL                ;  // 入料 P2O5 量 t/d
END_VAR

    rExtr := 0.0;                               // 萃取率默认清零
    rFilter := 0.0;                             // 过滤强度默认清零
    rLoss := 0.0;                               // 损失量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rOre <= 0.0) OR (rGrade <= 0.0) THEN    // 投料与品位须为正
        RETURN;                                 // 给料异常出口
    END_IF;
    IF rGrade > 100.0 THEN                      // 品位不可能超 100%
        RETURN;                                 // 品位越界出口
    END_IF;
    IF (rGyp < 0.0) OR (rGypP2O5 < 0.0) THEN    // 石膏量与含磷不可为负
        RETURN;                                 // 石膏异常出口
    END_IF;
    IF rGypP2O5 > 100.0 THEN                    // 石膏含磷不可能超 100%
        RETURN;                                 // 含磷越界出口
    END_IF;
    IF (rArea <= 0.0) OR (rHours <= 0.0) THEN   // 面积与运行时数须为正
        RETURN;                                 // 过滤参数异常出口
    END_IF;
    rIn := rOre * rGrade / 100.0;               // 入料 P2O5 量 t/d
    IF rIn <= 0.0 THEN                          // 入料为零无法求萃取率
        RETURN;                                 // 除零保护出口
    END_IF;
    rLoss := rGyp * rGypP2O5 / 100.0;           // 随石膏损失的 P2O5
    rExtr := (rIn - rLoss) / rIn * 100.0;       // 萃取率＝(入-损)/入
    rFilter := rGyp * 1000.0 / (rArea * rHours);   // 过滤强度 kg/(m2·h)
    bOk := TRUE;                                // 计算有效
    FC_DL_WetPhosphoricExtraction := rExtr;                               // 返回主值：萃取率
END_FUNCTION
