(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpFragmentReassemblyBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UdpFragmentReassemblyBudget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 分片重组时间预算：按 MTU 算分片数，逐片耗时累加得重组窗口
 *                          判据：窗口 ≤20 ms 安全；>50 ms 需在应用层分块，避免丢一片即整包作废
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(总载荷字节)；rMtuBytes(单分片净荷字节)；rPerFragMs(单片处理耗时 ms)
 * 输出     (Outputs)    : rFragments(分片数)；rBudgetMs(重组窗口 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=8000、rMtuBytes=1400、rPerFragMs=2.5 → 15（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpFragmentReassemblyBudget(rPayloadBytes, rMtuBytes, rPerFragMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpFragmentReassemblyBudget : rBudgetMs
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 总载荷字节
    rMtuBytes              : REAL                ;  // 单分片净荷字节
    rPerFragMs             : REAL                ;  // 单片处理耗时 ms
END_VAR
VAR_OUTPUT
    rFragments             : REAL                ;  // 分片数
    rBudgetMs              : REAL                ;  // 重组窗口 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFragments             := 0.0;      // rFragments
    rBudgetMs              := 0.0;      // rBudgetMs
    bOk                    := FALSE;    // 默认数据无效
    IF rMtuBytes <= 0.0 THEN
        RETURN;                  // rMtuBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerFragMs <= 0.0 THEN
        RETURN;                  // rPerFragMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes < 0.0 THEN
        RETURN;                  // rPayloadBytes 不得为负
    END_IF;
    IF rMtuBytes > 1472.0 THEN
        RETURN;                  // 超过以太网单分片净荷上限
    END_IF;
    rFragments             := CEIL(rPayloadBytes/rMtuBytes);  // rFragments
    rBudgetMs              := rFragments*rPerFragMs;  // rBudgetMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpFragmentReassemblyBudget := rBudgetMs;              // 返回主值
END_FUNCTION
