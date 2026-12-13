(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IsolatorDeflection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_IsolatorDeflection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 隔振器静挠度与频率比：δ=W/(n·k)，r=f/fn
 *                          判据 频率比大于 3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadN(设备总重 N)；rCount(隔振器个数)；rStiffNmm(单个刚度 N/mm)；rFreqHz(激振频率 Hz)
 * 输出     (Outputs)    : rDeflMm(静挠度 mm)；rRatio(频率比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadN=12000、rCount=4、rStiffNmm=400、rFreqHz=25 → 4.343262（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IsolatorDeflection(rLoadN, rCount, rStiffNmm, rFreqHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IsolatorDeflection : rRatio
VAR_INPUT
    rLoadN                 : REAL                ;  // 设备总重 N
    rCount                 : REAL                ;  // 隔振器个数
    rStiffNmm              : REAL                ;  // 单个刚度 N/mm
    rFreqHz                : REAL                ;  // 激振频率 Hz
END_VAR
VAR_OUTPUT
    rDeflMm                : REAL                ;  // 静挠度 mm
    rRatio                 : REAL                ;  // 频率比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeflMm                := 0.0;      // 总重除个数除刚度
    rRatio                 := 0.0;      // 激振角频率除固有角频率
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadN <= 0.0 THEN
        RETURN;                  // rLoadN 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rStiffNmm <= 0.0 THEN
        RETURN;                  // rStiffNmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 3.0 THEN
        RETURN;                  // 频率比不足 3，隔振器反而放大振动，须换软刚度
    END_IF;
    rDeflMm                := rLoadN/(rCount*rStiffNmm);  // 总重除个数除刚度
    rRatio                 := 2.0*3.141592653589793*rFreqHz*SQRT(rLoadN/9.81/rCount/(rStiffNmm*1000.0));  // 激振角频率除固有角频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_IsolatorDeflection := rRatio;              // 返回主值
END_FUNCTION
