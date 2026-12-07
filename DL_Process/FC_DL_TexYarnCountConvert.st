(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TexYarnCountConvert
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织·支数换算
 * 功能 (Function)       :
 *   纱线线密度四制换算：Tex / Nm（公制支数）/ Ne（英制棉支）/ Denier。
 *     Tex = 1000/Nm = 590.5/Ne = Den/9
 *   为什么必须一次给出四种表示：外贸订单写 Ne、化纤写 Denier、国标写 Tex、
 *   工艺单写 Nm，四个数在车间里同时出现；少换一个就会被口头估算带偏 5% 以上。
 *   590.5 是英制棉支常数（1 lb 840 yd 的定重制换算），不是 590——用 590 会让 Ne 偏大 0.08%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做换算；输入非正或制式码越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fVal          : REAL                     ｜ 输入值（>0）
// [IN  ] nFrom         : INT                      ｜ 来源制式：0=Tex 1=Nm 2=Ne 3=Denier
// [OUT ] fTex          : REAL                     ｜ 线密度 Tex（g/1000m）
// [OUT ] fNm           : REAL                     ｜ 公制支数 Nm
// [OUT ] fNe           : REAL                     ｜ 英制棉支 Ne
// [OUT ] fDen          : REAL                     ｜ 旦尼尔 Denier
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Tex = 1000/Nm = 590.5/Ne = Den/9
// 调用示例 / usage:
//   bOk := FC_DL_TexYarnCountConvert(fVal := 20.0, nFrom := 2, fTex => fT,
//            fNm => fN, fNe => fE, fDen => fD, bOk => bV);
//   // Ne 20 → Tex = 590.5/20 = 29.53；Nm = 33.86；Den = 265.7
// 扫描周期 / scan:  工艺单/订单评审时调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TexYarnCountConvert : BOOL
VAR_INPUT
    fVal           : REAL;
    nFrom          : INT;
END_VAR
VAR_OUTPUT
    fTex           : REAL;
    fNm            : REAL;
    fNe            : REAL;
    fDen           : REAL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fTex := 0.0; fNm := 0.0; fNe := 0.0; fDen := 0.0;
IF (fVal <= 0.0) OR (fVal > 100000.0) THEN
    FC_DL_TexYarnCountConvert := FALSE;
    RETURN;
END_IF;

// 段 1｜先归一到 Tex
CASE nFrom OF
    0: fTex := fVal;
    1: fTex := 1000.0 / fVal;
    2: fTex := 590.5 / fVal;
    3: fTex := fVal / 9.0;
ELSE
    FC_DL_TexYarnCountConvert := FALSE;
    RETURN;
END_CASE;

// 段 2｜由 Tex 派生其余三制（除零已由 fVal>0 保证）
fNm := 1000.0 / fTex;
fNe := 590.5 / fTex;
fDen := fTex * 9.0;
bOk := TRUE;
FC_DL_TexYarnCountConvert := bOk;
END_FUNCTION
