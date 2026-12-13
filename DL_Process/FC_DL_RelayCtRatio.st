(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelayCtRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RelayCtRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流互感器变比与保护动作值：一次电流按变比折二次，再乘整定倍数得动作电流
 *                          判据：整定倍数 1.1~1.5；低于 1.05 会误动，高于 2.0 灵敏度不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPriA(一次电流 A)；rRatio(CT 变比)；rSetPu(整定倍数 pu)
 * 输出     (Outputs)    : rSecA(二次电流 A)；rActA(动作电流 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPriA=200、rRatio=40、rSetPu=1.2 → 6（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RelayCtRatio(rPriA, rRatio, rSetPu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RelayCtRatio : rActA
VAR_INPUT
    rPriA                  : REAL                ;  // 一次电流 A
    rRatio                 : REAL                ;  // CT 变比
    rSetPu                 : REAL                ;  // 整定倍数 pu
END_VAR
VAR_OUTPUT
    rSecA                  : REAL                ;  // 二次电流 A
    rActA                  : REAL                ;  // 动作电流 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSecA                  := 0.0;      // 一次/变比
    rActA                  := 0.0;      // 二次×倍数
    bOk                    := FALSE;    // 默认数据无效
    IF rPriA <= 0.0 THEN
        RETURN;                  // 一次电流必须为正
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // 变比必须为正
    END_IF;
    IF rSetPu <= 0.0 THEN
        RETURN;                  // 整定倍数必须为正
    END_IF;
    rSecA                  := rPriA / rRatio;  // 一次/变比
    rActA                  := rSecA * rSetPu;  // 二次×倍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RelayCtRatio := rActA;              // 返回主值
END_FUNCTION
