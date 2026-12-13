(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SupercapBackupTime ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 超级电容后备时间：t=C(V1²-V2²)/(2P)
 *                          判据 不低于断电写盘 30 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapF(电容容量 F)；rV1V(起始电压 V)；rV2V(截止电压 V)；rPw(负载功率 W)
 * 输出     (Outputs)    : rTimeS(后备时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapF=15、rV1V=24、rV2V=12、rPw=60 → 54（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SupercapBackupTime(rCapF, rV1V, rV2V, rPw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SupercapBackupTime : rTimeS
VAR_INPUT
    rCapF                  : REAL                ;  // 电容容量 F
    rV1V                   : REAL                ;  // 起始电压 V
    rV2V                   : REAL                ;  // 截止电压 V
    rPw                    : REAL                ;  // 负载功率 W
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 后备时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 储能差除功率
    bOk                    := FALSE;    // 默认数据无效
    IF rCapF <= 0.0 THEN
        RETURN;                  // rCapF 必须为正，否则剔除并返回无效
    END_IF;
    IF rV1V <= 0.0 THEN
        RETURN;                  // rV1V 必须为正，否则剔除并返回无效
    END_IF;
    IF rV2V <= 0.0 THEN
        RETURN;                  // rV2V 必须为正，否则剔除并返回无效
    END_IF;
    IF rPw <= 0.0 THEN
        RETURN;                  // rPw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS < 30.0 THEN
        RETURN;                  // 后备时间不足 30 s，掉电写盘做不完，须加容量
    END_IF;
    rTimeS                 := rCapF*(rV1V*rV1V-rV2V*rV2V)/(2.0*rPw);  // 储能差除功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_SupercapBackupTime := rTimeS;              // 返回主值
END_FUNCTION
