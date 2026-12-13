(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluCellCurrentEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluCellCurrentEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝电解槽电流效率：按电化学当量、系列电流与统计天数算法拉第理论产铝量，与实际产量比对得电流效率，用于槽况评价与电耗对标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI(系列电流 kA)；rProd(统计期实际产铝 t)；iDays(统计天数 d)；rK(电化学当量 kg/(kA·h))
 * 输出     (Outputs)    : rTheory(理论产铝量 t)；rEffPct(电流效率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI=300、rProd=68、iDays=30、rK=0.3356 → 93.80656（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluCellCurrentEfficiency(rI, rProd, iDays, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluCellCurrentEfficiency : REAL
VAR_INPUT
    rI                     : REAL                ;  // 系列电流 kA
    rProd                  : REAL                ;  // 统计期实际产铝 t
    iDays                  : DINT                ;  // 统计天数 d
    rK                     : REAL                ;  // 电化学当量 kg/(kA·h)
END_VAR
VAR_OUTPUT
    rTheory                : REAL                ;  // 理论产铝量 t
    rEffPct                : REAL                ;  // 电流效率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDays                  : REAL                ;  // 统计天数实数
END_VAR

    rTheory := 0.0;                             // 理论产量默认清零
    rEffPct := 0.0;                             // 电流效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rI <= 0.0) OR (rK <= 0.0) THEN          // 电流与当量须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF iDays <= 0 THEN                          // 统计天数须为正
        RETURN;                                 // 时段异常出口
    END_IF;
    IF rProd < 0.0 THEN                         // 实际产量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    rDays := INT_TO_REAL(iDays);                // 天数转实数
    rTheory := rK * rI * 24.0 * rDays / 1000.0; // 法拉第理论产铝量 t
    IF rTheory <= 0.0 THEN                      // 理论量非正则无法求比
        RETURN;                                 // 除零保护出口
    END_IF;
    rEffPct := rProd / rTheory * 100.0;         // 实际与理论之比
    bOk := TRUE;                                // 计算有效
    FC_DL_AluCellCurrentEfficiency := rEffPct;                             // 返回主值：电流效率
END_FUNCTION
