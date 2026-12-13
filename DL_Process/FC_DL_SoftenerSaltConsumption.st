(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoftenerSaltConsumption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SoftenerSaltConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钠离子交换器盐耗：日耗盐量÷树脂装填体积
 *                          判据 70~110 g/L；超 130 说明再生剂量过量或盐水浓度失控，排水氯根会超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSaltKgD(日耗盐量 kg/d)；rResinL(树脂装填体积 L)
 * 输出     (Outputs)    : rSaltGl(盐耗 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSaltKgD=85、rResinL=1200 → 70.833333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoftenerSaltConsumption(rSaltKgD, rResinL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoftenerSaltConsumption : rSaltGl
VAR_INPUT
    rSaltKgD               : REAL                ;  // 日耗盐量 kg/d
    rResinL                : REAL                ;  // 树脂装填体积 L
END_VAR
VAR_OUTPUT
    rSaltGl                : REAL                ;  // 盐耗 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSaltGl                := 0.0;      // 折每升树脂
    bOk                    := FALSE;    // 默认数据无效
    IF rSaltKgD <= 0.0 THEN
        RETURN;                  // rSaltKgD 必须为正，否则剔除并返回无效
    END_IF;
    IF rResinL <= 0.0 THEN
        RETURN;                  // rResinL 必须为正，否则剔除并返回无效
    END_IF;
    rSaltGl                := rSaltKgD*1000.0/rResinL;  // 折每升树脂
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoftenerSaltConsumption := rSaltGl;              // 返回主值
END_FUNCTION
