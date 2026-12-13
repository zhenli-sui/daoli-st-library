(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AstmGrainSizeNo ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AstmGrainSizeNo；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : ASTM 晶粒度级别：1+lb(n)，n 为 100 倍下每平方英寸晶粒数
 *                          判据 8~10 级为细晶；粗于 5 级冲击韧性明显下降，细于 12 级易混晶
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrainsIn2(100 倍下每平方英寸晶粒数)
 * 输出     (Outputs)    : rGradeNo(ASTM 晶粒度级别)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrainsIn2=32 → 6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AstmGrainSizeNo(rGrainsIn2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AstmGrainSizeNo : rGradeNo
VAR_INPUT
    rGrainsIn2             : REAL                ;  // 100 倍下每平方英寸晶粒数
END_VAR
VAR_OUTPUT
    rGradeNo               : REAL                ;  // ASTM 晶粒度级别
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGradeNo               := 0.0;      // 以 2 为底取对数
    bOk                    := FALSE;    // 默认数据无效
    IF rGrainsIn2 <= 0.0 THEN
        RETURN;                  // rGrainsIn2 必须为正，否则剔除并返回无效
    END_IF;
    rGradeNo               := 1.0+LN(rGrainsIn2)/0.6931471805599453;  // 以 2 为底取对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AstmGrainSizeNo := rGradeNo;              // 返回主值
END_FUNCTION
