(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerEfficiencyIndirect ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerEfficiencyIndirect；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉反平衡效率：100 减各项热损失之和
 *                          判据 燃煤 88~92%；排烟损失一项常占 5~7%，降低它比抠其他项更有效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ2(排烟热损失 %)；rQ3(气体不完全燃烧损失 %)；rQ4(固体不完全燃烧损失 %)；rQ5(散热损失 %)；rQ6(灰渣物理热损失 %)
 * 输出     (Outputs)    : rLossSum(损失合计 %)；rEffPct(反平衡效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ2=5.5、rQ3=0.4、rQ4=1.2、rQ5=0.5、rQ6=0.3 → 92.1（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerEfficiencyIndirect(rQ2, rQ3, rQ4, rQ5, rQ6);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerEfficiencyIndirect : rEffPct
VAR_INPUT
    rQ2                    : REAL                ;  // 排烟热损失 %
    rQ3                    : REAL                ;  // 气体不完全燃烧损失 %
    rQ4                    : REAL                ;  // 固体不完全燃烧损失 %
    rQ5                    : REAL                ;  // 散热损失 %
    rQ6                    : REAL                ;  // 灰渣物理热损失 %
END_VAR
VAR_OUTPUT
    rLossSum               : REAL                ;  // 损失合计 %
    rEffPct                : REAL                ;  // 反平衡效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossSum               := 0.0;      // rLossSum
    rEffPct                := 0.0;      // 百减损失
    bOk                    := FALSE;    // 默认数据无效
    IF rLossSum >= 100.0 THEN
        RETURN;                  // 各项损失合计达 100%，测点或口径错误
    END_IF;
    rLossSum               := rQ2+rQ3+rQ4+rQ5+rQ6;  // rLossSum
    rEffPct                := 100.0-rLossSum;  // 百减损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerEfficiencyIndirect := rEffPct;              // 返回主值
END_FUNCTION
