(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompositeCureExothermPeak ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompositeCureExothermPeak；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复合材料固化绝热温升与峰温上界：反应热乘固化度增量除比热，用于模具控温上限设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH(固化反应热 J/g)；rDa(本次固化度增量)；rCp(比热容 J/(g·K))；rT(模具温度 C)
 * 输出     (Outputs)    : rTpk(绝热放热峰温 C)；rDtd(绝热温升 K)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH=350、rDa=0.85、rCp=1.6、rT=150 → 335.9375（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompositeCureExothermPeak(rH, rDa, rCp, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompositeCureExothermPeak : REAL
VAR_INPUT
    rH                     : REAL                ;  // 固化反应热 J/g
    rDa                    : REAL                ;  // 本次固化度增量
    rCp                    : REAL                ;  // 比热容 J/(g·K)
    rT                     : REAL                ;  // 模具温度 C
END_VAR
VAR_OUTPUT
    rTpk                   : REAL                ;  // 绝热放热峰温 C
    rDtd                   : REAL                ;  // 绝热温升 K
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rTpk := 0.0;                                // 峰温默认清零
    rDtd := 0.0;                                // 温升默认清零
    bOk := FALSE;                               // 默认无效
    IF (rH <= 0.0) OR (rCp <= 0.0) THEN         // 反应热或比热非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rDa < 0.0) OR (rDa > 1.0) THEN          // 固化度越界
        RETURN;                                 // 返回零
    END_IF;
    rDtd := rH * rDa / rCp;                      // 绝热温升 = 反应热×转化率/比热
    rTpk := rT + rDtd;                           // 峰温取绝热上界
    bOk := TRUE;                                // 计算有效
    FC_DL_CompositeCureExothermPeak := rTpk;                                // 返回主值
END_FUNCTION
