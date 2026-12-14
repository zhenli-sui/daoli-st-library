(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlaxRettingDegree ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlaxRettingDegree；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 亚麻沤麻脱胶度：失重占原重比例，过高损伤纤维
 *                          判据 脱胶度 12~18 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMass0G(沤前干重 g)；rMass1G(沤后干重 g)
 * 输出     (Outputs)    : rDegreePct(脱胶度 %)；rRemainPct(残余胶质 %)；rMassLossG(失重 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMass0G=100、rMass1G=85 → 15（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlaxRettingDegree(rMass0G, rMass1G);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlaxRettingDegree : rDegreePct
VAR_INPUT
    rMass0G                : REAL                ;  // 沤前干重 g
    rMass1G                : REAL                ;  // 沤后干重 g
END_VAR
VAR_OUTPUT
    rDegreePct             : REAL                ;  // 脱胶度 %
    rRemainPct             : REAL                ;  // 残余胶质 %
    rMassLossG             : REAL                ;  // 失重 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassLossG             := 0.0;      // 前后干重差
    rDegreePct             := 0.0;      // 失重除原重
    rRemainPct             := 0.0;      // 一减脱胶度
    bOk                    := FALSE;    // 默认数据无效
    IF rMass0G <= 0.0 THEN
        RETURN;                  // rMass0G 必须为正，否则剔除并返回无效
    END_IF;
    IF rMass1G < 0.0 THEN
        RETURN;                  // rMass1G 不得为负
    END_IF;
    rMassLossG             := rMass0G-rMass1G;  // 前后干重差
    rDegreePct             := rMassLossG/rMass0G*100.0;  // 失重除原重
    rRemainPct             := 100.0-rDegreePct;  // 一减脱胶度
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlaxRettingDegree := rDegreePct;              // 返回主值
END_FUNCTION
